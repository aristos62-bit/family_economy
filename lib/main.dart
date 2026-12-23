import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'firebase_options.dart';
import 'presentation/screens/splash/splash_screen.dart';
import 'package:family_economy/providers/theme_provider.dart';
import 'package:family_economy/core/theme/app_theme.dart';
import 'package:family_economy/core/theme/ui_tokens.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:family_economy/core/utils/debug_config.dart';
import 'package:family_economy/core/utils/firestore_cache_policy.dart';
import 'package:family_economy/core/utils/message_policy.dart';
import 'package:family_economy/core/services/database_cleanup_service.dart';
import 'package:family_economy/core/services/session_cleanup_service.dart';
import 'package:family_economy/core/services/offline_transaction_reconciler.dart';
import 'package:family_economy/core/accessibility/accessibility_service.dart';

// ✅ Offline support imports
import 'package:family_economy/core/services/auth_service.dart';
import 'package:family_economy/core/services/auth_session_watcher.dart';
import 'package:family_economy/core/services/connectivity_service.dart';
import 'package:family_economy/core/services/deletion_guard_service.dart';
import 'package:family_economy/core/services/session_lock_service.dart';
import 'package:family_economy/core/widgets/lock_gate.dart';
import 'package:family_economy/core/widgets/privacy_shield.dart';
import 'package:family_economy/core/widgets/startup_error_view.dart';
import 'package:family_economy/presentation/auth/app_start.dart';
import 'package:family_economy/presentation/auth/login_page.dart';

// ✅ ΝΕΟΣ: Scheduled transactions

// ✅ ΝΕΕΣ ΓΡΑΜΜΕΣ: Notifications
import 'package:family_economy/services/notifications_service.dart';

// ✅ Global navigator key
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  DebugConfig.startup("APP START");

  try {
    await _startApplication();
  } catch (e) {
    DebugConfig.print('Firebase initialization error: $e');
    runApp(ErrorApp(onRetry: _startApplication));
  }
}

// ✅ E58: μία φορά ανά διεργασία — το «Δοκιμή ξανά» τα επαναχρησιμοποιεί.
ThemeProvider? _themeProvider;
ConnectivityService? _connectivityService;
bool _startupAttempted = false;
bool _reconcilerWired = false;

const Duration _themeInitTimeout = Duration(seconds: 4);
const Duration _notificationsInitTimeout = Duration(seconds: 6);
const Duration _firestoreCacheCleanupTimeout = Duration(seconds: 5);
const Duration _firestoreCachePrefsTimeout = Duration(seconds: 2);

typedef StartupDependencies = ({
  ThemeProvider themeProvider,
  ConnectivityService connectivityService,
});

/// Εκτελεί τις βοηθητικές αρχικοποιήσεις **μέσα** στο δοχείο σφάλματος (E58).
///
/// Theme/notifications είναι best-effort: σε σφάλμα ή λήξη χρόνου
/// καταγράφονται και η εκκίνηση συνεχίζει (ο χρήστης δεν χάνει την εφαρμογή
/// για ένα μη κρίσιμο βήμα). Η δημιουργία του [ConnectivityService] διαδίδει
/// το σφάλμα, ώστε να εμφανιστεί η οθόνη `ErrorApp` αντί για κενή οθόνη.
Future<StartupDependencies> prepareStartup({
  Future<void> Function()? initTheme,
  Future<void> Function()? initNotifications,
  ConnectivityService Function()? createConnectivity,
  Duration themeTimeout = _themeInitTimeout,
  Duration notificationsTimeout = _notificationsInitTimeout,
}) async {
  final theme = _themeProvider ??= ThemeProvider();

  if (!theme.isInitialized) {
    try {
      await (initTheme ?? theme.initialize)().timeout(themeTimeout);
      DebugConfig.startup("ThemeProvider initialized");
    } on TimeoutException {
      DebugConfig.print('⚠️ Theme init timed out — continuing with defaults');
    } catch (e) {
      DebugConfig.print('⚠️ Theme init failed (continuing): $e');
    }
  }

  final notificationsInit =
      initNotifications ??
      () => NotificationsService().initialize(requestPermissions: false);
  try {
    await notificationsInit().timeout(notificationsTimeout);
    DebugConfig.startup("NotificationsService initialized");
  } on TimeoutException {
    DebugConfig.print('⚠️ Notifications init timed out — continuing');
  } catch (e) {
    DebugConfig.print('⚠️ Notifications init failed (continuing): $e');
  }

  final connectivity = _connectivityService ??=
      (createConnectivity ?? ConnectivityService.new)();
  DebugConfig.startup("ConnectivityService ready");

  return (themeProvider: theme, connectivityService: connectivity);
}

/// E120: συνδέει το connectivity service με τον reconciler του journal.
///
/// Τρέχει μία φορά ανά διεργασία· το auth listener καλύπτει την περίπτωση
/// όπου η σύνδεση επιβεβαιώθηκε πριν αποκατασταθεί ο χρήστης.
void _setupOfflineReconciler(ConnectivityService connectivityService) {
  if (_reconcilerWired) return;
  _reconcilerWired = true;

  void reconcileIfSignedIn() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    unawaited(_runPostAuthMaintenance(uid, connectivityService));
  }

  connectivityService.onConfirmedOnline = reconcileIfSignedIn;

  FirebaseAuth.instance.authStateChanges().listen((user) {
    final rejected = OfflineTransactionReconciler.instance.rejected;
    if (user == null) {
      rejected.value = const [];
      return;
    }
    // AUD-047: καθαρισμός πριν το νέο reconcile — όχι ξένες απορρίψεις.
    rejected.value = const [];
    if (connectivityService.isOnline) reconcileIfSignedIn();
  });
}

/// E120 + AUD-033: reconciliation του journal και, μετά, αυτόματη
/// εκκαθάριση tombstones όταν επιτρέπεται. Κανένα σφάλμα δεν πετά.
Future<void> _runPostAuthMaintenance(
  String uid,
  ConnectivityService connectivityService,
) async {
  try {
    await OfflineTransactionReconciler.instance.reconcile(uid);
  } catch (e) {
    DebugConfig.print('⚠️ reconcile failed: $e');
  }
  try {
    await DatabaseCleanupService(
      userId: uid,
    ).runAutoPurgeIfDue(isOnline: connectivityService.isOnline);
  } catch (e) {
    DebugConfig.print('⚠️ auto cleanup failed: $e');
  }
}

/// Πλήρης εκκίνηση: βοηθητικές αρχικοποιήσεις + Firebase. Καλείται και από
/// το «Δοκιμή ξανά» της [ErrorApp]· όλα τα βήματα είναι επαναχρησιμοποιήσιμα.
Future<void> _startApplication() async {
  final isRetry = _startupAttempted;
  _startupAttempted = true;

  final deps = await prepareStartup();

  await _bootstrap(
    themeProvider: deps.themeProvider,
    connectivityService: deps.connectivityService,
    isRetry: isRetry,
  );
}

@visibleForTesting
void resetStartupForTest() {
  AuthSessionWatcher.instance.stop();
  _themeProvider = null;
  _connectivityService = null;
  _startupAttempted = false;
  _reconcilerWired = false;
}

/// AUD-014: one-time καθαρισμός της παλιάς Web cache (IndexedDB).
///
/// Το Web χρησιμοποιεί πλέον memory-only cache· το IndexedDB παλιών
/// εκδόσεων μπορεί να περιέχει οικονομικά δεδομένα. Το cleanup είναι
/// best-effort: αν αποτύχει, το flag μένει unset και ξαναδοκιμάζει στην
/// επόμενη εκκίνηση. Δεν είναι secure erase — απλώς απομακρύνει το cache.
Future<void> _clearLegacyWebCacheIfNeeded() async {
  if (!kIsWeb) return;

  late final SharedPreferences prefs;
  try {
    prefs = await SharedPreferences.getInstance().timeout(
      _firestoreCachePrefsTimeout,
    );
  } catch (e) {
    DebugConfig.print('⚠️ Firestore legacy cache prefs: $e');
    return;
  }

  final flagSet =
      prefs.getBool(FirestoreCachePolicy.legacyWebCacheClearedKey) ?? false;
  if (!FirestoreCachePolicy.shouldClearLegacyWebCache(
    isWeb: kIsWeb,
    flagSet: flagSet,
  )) {
    return;
  }

  try {
    await FirebaseFirestore.instance.clearPersistence().timeout(
      _firestoreCacheCleanupTimeout,
    );
    await prefs.setBool(FirestoreCachePolicy.legacyWebCacheClearedKey, true);
    DebugConfig.print('↑ Firestore legacy Web cache cleared');
  } catch (e) {
    DebugConfig.print('⚠️ Firestore legacy Web cache cleanup: $e');
  }
}

/// Αρχικοποίηση Firebase/Firestore και εκκίνηση της εφαρμογής.
/// Καλείται ξανά από την [ErrorApp] («Δοκιμή ξανά») — L18.
Future<void> _bootstrap({
  required ThemeProvider themeProvider,
  required ConnectivityService connectivityService,
  bool isRetry = false,
}) async {
  DebugConfig.startup(isRetry ? "Bootstrap retry" : "Firebase init");

  // Σε επανάληψη, αν το Firebase app υπάρχει ήδη από την προηγούμενη
  // προσπάθεια, δεν ξανακαλούμε initializeApp (μη εγγυημένη idempotency).
  if (isRetry && Firebase.apps.isNotEmpty) {
    DebugConfig.print(
      '↑ Firebase app already initialized — skip initializeApp',
    );
  } else {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }
  DebugConfig.startup("Firebase initialized");

  // ✅ Αναμονή για φόρτωση auth state (για Windows/Desktop)
  // Στα Windows, το Firebase Auth χρειάζεται λίγο χρόνο να φορτώσει
  // το persisted user state από το local storage.
  // AUD-016: μόνο με επιβεβαιωμένο πρώτο event επιτρέπεται cleanup.
  var authConfirmed = false;
  try {
    await FirebaseAuth.instance.authStateChanges().first.timeout(
      const Duration(seconds: 2),
    );
    authConfirmed = true;
    DebugConfig.print('↑ Firebase Auth state initialized');
    DebugConfig.startup("Firebase Auth state ready");
  } on TimeoutException {
    DebugConfig.print('⚠️ Auth state initialization: timeout');
  } catch (e) {
    DebugConfig.print('⚠️ Auth state initialization: $e');
  }

  // AUD-014: πολιτική cache ανά πλατφόρμα.
  // Web: memory-only (καμία εγγραφή οικονομικών σε IndexedDB).
  // Android/Windows: persistent cache με όριο 100 MB.
  // best-effort: σε επανάληψη το instance μπορεί να έχει ήδη ξεκινήσει και
  // η αλλαγή settings δεν επιτρέπεται — δεν μπλοκάρει την εκκίνηση (L18).
  final isWeb = kIsWeb;
  final persistenceEnabled = FirestoreCachePolicy.persistenceEnabled(
    isWeb: isWeb,
  );
  try {
    FirebaseFirestore.instance.settings = Settings(
      persistenceEnabled: persistenceEnabled,
      cacheSizeBytes: FirestoreCachePolicy.cacheSizeBytes,
    );
    DebugConfig.print(
      '↑ Firestore cache: persistence=$persistenceEnabled, '
      'limit=${FirestoreCachePolicy.cacheSizeBytes} bytes',
    );
  } catch (e) {
    DebugConfig.print('⚠️ Firestore settings: $e');
  }

  // AUD-016: εκκαθάριση τοπικών δεδομένων προηγούμενης συνεδρίας.
  // Τρέχει μετά τα settings και πριν την πρώτη ανάγνωση Firestore.
  await SessionCleanupService.instance.runStartupCleanup(
    authConfirmed: authConfirmed,
  );

  // AUD-014: one-time cleanup της παλιάς Web cache, μετά τα settings και
  // πριν την πρώτη ανάγνωση Firestore (app_start.dart).
  await _clearLegacyWebCacheIfNeeded();

  // Firestore logging (E133: στο Web το static setLoggingEnabled αγγίζει το
  // singleton platform χωρίς settings → default getFirestore() και μετά το
  // initializeFirestore με τα settings του AUD-014 πετά failed-precondition).
  if (!kIsWeb) {
    FirebaseFirestore.setLoggingEnabled(DebugConfig.isDebug);
  }
  DebugConfig.startup("Firestore configured");

  // E120: reconciliation του offline journal μόλις υπάρξει σύνδεση/χρήστης.
  // E167: μετά τα Firestore settings, το startup cleanup και το logging —
  // πριν το runApp, ώστε να μη αγγίξει Firestore πριν ρυθμιστεί.
  _setupOfflineReconciler(connectivityService);

  // SEC-006a: το composition root ορίζει την πλοήγηση του guard, ώστε το
  // `core/` να μη γνωρίζει σελίδες.
  DeletionGuardService.instance.onLocked = () async {
    navigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginRegisterPage()),
      (route) => false,
    );
  };

  // E109: «Αποσύνδεση» από την κλειδωμένη οθόνη — ίδιο pattern με τον guard.
  SessionLockService.instance.onSignOutRequested = () async {
    await AuthService().signOut();
    navigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginRegisterPage()),
      (route) => false,
    );
  };

  // AUD-013: αντίδραση σε αλλαγή auth state μετά την εκκίνηση.
  // Η πλοήγηση ανήκει στο composition root· ο watcher καλεί τα callbacks
  // post-frame και επαναλαμβάνει αν ο navigator δεν είναι έτοιμος.
  final authSessionWatcher = AuthSessionWatcher.instance;
  authSessionWatcher.onSessionExpired = () {
    final navigator = navigatorKey.currentState;
    if (navigator == null) return false;
    navigator.pushAndRemoveUntil(
      PageRouteBuilder(
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
        pageBuilder: (_, _, _) => const LoginRegisterPage(
          initialMessage: MessagePolicy.sessionExpired,
        ),
      ),
      (route) => false,
    );
    return true;
  };
  authSessionWatcher.onAccountSwitched = () {
    final navigator = navigatorKey.currentState;
    if (navigator == null) return false;
    navigator.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AppStart()),
      (route) => false,
    );
    return true;
  };

  DebugConfig.startup("runApp starting");
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<ThemeProvider>.value(value: themeProvider),
        // ✅ ΑΛΛΑΓΗ: Χρήση .value αντί για create
        ChangeNotifierProvider<ConnectivityService>.value(
          value: connectivityService,
        ),
      ],
      child: const MyApp(),
    ),
  );
  AuthSessionWatcher.instance.start();
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final tp = context.watch<ThemeProvider>();

    return MaterialApp(
      // ✅ ΝΕΟΣ: Global navigator key
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,

      // ✅ Localization support for Greek
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [
        Locale('el', 'GR'), // Greek
        Locale('en', 'US'), // English (fallback)
      ],

      // ✅ Χρησιμοποιούμε τα themes σου
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: tp.themeMode,

      // ✅ Προστασία text scaling + Offline Banner
      builder: (context, child) {
        final mediaQuery = MediaQuery.of(context);
        final textScaler = TextScaler.linear(
          mediaQuery.textScaler.scale(1.0).clamp(0.85, 1.45),
        );

        return PrivacyShield(
          child: MediaQuery(
            data: mediaQuery.copyWith(textScaler: textScaler),
            child: AnnouncementOverlay(
              child: LockGate(child: child ?? const SizedBox.shrink()),
            ),
          ),
        );
      },

      home: const SplashScreen(),
    );
  }
}

/// ✅ Error screen για Firebase initialization failures (L18)
/// L11: χωρίς raw σφάλμα — μόνο σταθερά μηνύματα προς χρήστη.
class ErrorApp extends StatefulWidget {
  /// Επανάληψη αρχικοποίησης. Σε επιτυχία καλεί `runApp` και το δέντρο
  /// αντικαθίσταται· σε αποτυχία πετά, ώστε η οθόνη να δείξει το νέο σφάλμα.
  final Future<void> Function() onRetry;

  const ErrorApp({super.key, required this.onRetry});

  @override
  State<ErrorApp> createState() => _ErrorAppState();
}

class _ErrorAppState extends State<ErrorApp> {
  /// Όριο για μία προσπάθεια επανάληψης: αν το `_bootstrap` κολλήσει, ο
  /// χρήστης δεν πρέπει να μείνει μόνιμα στο «Νέα προσπάθεια…».
  static const Duration _retryTimeout = Duration(seconds: 20);

  /// Σταθερό μήνυμα αποτυχίας· ποτέ raw exception (L11).
  String _failure = '';
  bool _retrying = false;
  int _attempts = 0;

  Future<void> _handleRetry() async {
    if (_retrying) return;

    setState(() => _retrying = true);

    try {
      final attempt = widget.onRetry();
      // Αν ολοκληρωθεί μετά το timeout (π.χ. αργή επιτυχία), το αποτέλεσμα
      // ή το σφάλμα του δεν πρέπει να βγει uncaught.
      attempt.ignore();
      await attempt.timeout(_retryTimeout);
      // Σε επιτυχία το runApp έχει ήδη αντικαταστήσει το δέντρο.
      if (!mounted) return;
      setState(() => _retrying = false);
    } on TimeoutException {
      if (!mounted) return;
      setState(() {
        _failure =
            'Η αρχικοποίηση δεν ολοκληρώθηκε σε '
            '${_retryTimeout.inSeconds} δευτερόλεπτα.';
        _attempts++;
        _retrying = false;
      });
      DebugConfig.print('ErrorApp retry timed out');
      AccessibilityService.announceError(
        'Λήξη χρόνου στην επανάληψη αρχικοποίησης',
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _failure = 'Η επανάληψη απέτυχε.';
        _attempts++;
        _retrying = false;
      });
      DebugConfig.print('ErrorApp retry failed: $e');
      AccessibilityService.announceError('Αποτυχία επανάληψης αρχικοποίησης.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final details = _attempts > 0 ? '$_failure\nΠροσπάθειες: $_attempts' : null;

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      home: Builder(
        builder: (context) {
          final brightness = Theme.of(context).brightness;
          return Scaffold(
            backgroundColor: Color.alphaBlend(
              ColorsUI.getError(brightness).withValues(alpha: 0.15),
              ColorsUI.getBackground(brightness),
            ),
            body: StartupErrorView(
              title: 'Σφάλμα Αρχικοποίησης',
              message:
                  'Η εφαρμογή δεν μπόρεσε να ολοκληρώσει την αρχικοποίηση.',
              details: details,
              primaryLabel: _retrying ? 'Νέα προσπάθεια…' : 'Δοκιμή ξανά',
              primaryIcon: Icons.refresh,
              primaryEnabled: !_retrying,
              onPrimary: _handleRetry,
            ),
          );
        },
      ),
    );
  }
}
