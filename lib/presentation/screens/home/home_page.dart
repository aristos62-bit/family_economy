import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:family_economy/core/accessibility/accessibility_service.dart';
import 'package:family_economy/core/messaging/app_messenger.dart';
import 'package:family_economy/core/services/connectivity_service.dart';
import 'package:family_economy/core/services/session_lock_service.dart';
import 'package:family_economy/core/session/session_scope.dart';
import 'package:family_economy/core/theme/ui_tokens.dart';
import 'package:family_economy/presentation/screens/transactions/transaction_entry_page.dart';
import 'package:family_economy/presentation/screens/options/options_page.dart';
import 'package:family_economy/presentation/screens/accounts/accounts_page.dart';
import 'package:family_economy/presentation/screens/scheduled/scheduled_transactions_page.dart';
import 'package:family_economy/presentation/screens/budget/budget_page.dart';
import 'package:family_economy/services/scheduled_transactions_service.dart';
import 'package:family_economy/core/utils/amount_parser.dart';
import 'package:family_economy/core/utils/currency_formatter.dart';
import 'package:family_economy/core/utils/debug_config.dart';
import 'package:family_economy/core/utils/message_policy.dart';
import 'package:family_economy/core/utils/transaction_reference_policy.dart';
import 'package:family_economy/core/utils/transaction_write_policy.dart';
import 'package:family_economy/core/utils/write_outcome.dart';
import 'package:family_economy/core/data/user_doc_policy.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:family_economy/core/utils/scheduled_check_policy.dart';
import 'package:family_economy/presentation/screens/charts/chart_layout_prefs.dart';
import 'package:family_economy/presentation/screens/charts/general_view_page.dart';
import 'package:family_economy/presentation/screens/calendar/calendar_page.dart';
import 'package:family_economy/core/widgets/offline_appbar_chip.dart';
import 'package:family_economy/core/widgets/offline_rejected_banner.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, this.initialChartLayout});

  /// Διάταξη γραφημάτων που έχει ήδη διαβαστεί πριν την Αρχική.
  final ChartLayout? initialChartLayout;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  int _selectedIndex = 0;

  // ✅ PageController για swipe functionality
  late final PageController _pageController;

  // ✅ Timer για periodic check
  Timer? _scheduledCheckTimer;

  // AUD-022: αποφυγή παράλληλων ελέγχων (timer + startup/χειροκίνητος)
  bool _scheduledCheckRunning = false;

  // AUD-046: connectivity listener (rising edge offline → online)
  ConnectivityService? _connectivity;
  bool _wasOnline = false;

  // AUD-046-R4: throttle στο resume check (30″).
  DateTime? _lastResumeCheckAt;

  // 7 tabs
  final List<IconData> _icons = const [
    Icons.home_rounded,
    Icons.swap_horiz_rounded,
    Icons.account_balance_wallet_rounded,
    Icons.event_available_rounded,
    Icons.calendar_month_rounded,
    Icons.pie_chart_rounded,
    Icons.settings_rounded,
  ];

  final List<String> _tabNames = const [
    'Αρχική',
    'Συναλλαγές',
    'Λογαριασμοί',
    'Προγραμματισμένες Κινήσεις',
    'Ημερολόγιο',
    'Προϋπολογισμοί',
    'Ρυθμίσεις',
  ];

  @override
  void initState() {
    super.initState();

    // ✅ ΔΙΟΡΘΩΣΗ: ΔΕΝ cache-άρουμε το userId εδώ (SessionScope δεν είναι διαθέσιμο)

    // ✅ Initialize PageController
    _pageController = PageController(initialPage: _selectedIndex);

    // AUD-046: lifecycle (resume) + lock/obscured listeners για re-entry
    WidgetsBinding.instance.addObserver(this);
    SessionLockService.instance.locked.addListener(_onLockStateChanged);
    SessionLockService.instance.obscured.addListener(_onObscuredChanged);

    // ✅ Timer για scheduled transactions check
    _scheduledCheckTimer = Timer.periodic(
      const Duration(hours: 1),
      (_) => _checkScheduledTransactions(),
    );

    // ✅ ΠΡΟΣΘΗΚΗ: Κλήση για startup executions check
    _checkStartupExecutions();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    // AUD-046: ακρόαση online rising edge από τον global ConnectivityService.
    final connectivity = context.read<ConnectivityService>();
    if (identical(connectivity, _connectivity)) return;
    _connectivity?.removeListener(_onConnectivityChanged);
    _connectivity = connectivity;
    _wasOnline = connectivity.isOnline;
    connectivity.addListener(_onConnectivityChanged);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    SessionLockService.instance.locked.removeListener(_onLockStateChanged);
    SessionLockService.instance.obscured.removeListener(_onObscuredChanged);
    _connectivity?.removeListener(_onConnectivityChanged);
    _connectivity = null;
    _pageController.dispose();
    _scheduledCheckTimer?.cancel();
    super.dispose();
  }

  // AUD-046: έλεγχος σε resume (κρατάμε και τη ροή διαλόγων ζωντανή).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    if (!mounted) return;
    _requestFailedDialogs();

    // AUD-046-R4: throttle στα συχνά inactive→resumed (βιομετρικό/system
    // dialogs/focus) — όχι νέο Firestore query μέσα σε 30″.
    final now = DateTime.now();
    if (!ScheduledCheckPolicy.shouldRunResumeCheck(
      lastCheckAt: _lastResumeCheckAt,
      now: now,
    )) {
      return;
    }
    _lastResumeCheckAt = now;
    unawaited(_checkScheduledTransactions());
  }

  void _onConnectivityChanged() {
    final connectivity = _connectivity;
    if (connectivity == null) return;
    final isOnline = connectivity.isOnline;
    final rising = ScheduledCheckPolicy.isOnlineRisingEdge(
      wasOnline: _wasOnline,
      isOnline: isOnline,
    );
    _wasOnline = isOnline;
    if (!rising || !mounted) return;

    DebugConfig.print('🌐 Online restored — scheduled check');
    unawaited(_checkScheduledTransactions());
  }

  void _onLockStateChanged() {
    if (SessionLockService.instance.locked.value || !_pendingFailedDialogs) {
      return;
    }
    _requestFailedDialogs();
  }

  void _onObscuredChanged() {
    if (SessionLockService.instance.obscured.value || !_pendingFailedDialogs) {
      return;
    }
    _requestFailedDialogs();
  }

  // ✅ ΝΕΟΣ ΜΕΘΟΔΟΣ 1: Check αν εκτελέστηκαν κινήσεις στο startup
  void _checkStartupExecutions() {
    // Use PostFrameCallback to ensure HomePage is fully mounted
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      // Check if there were executions on app start
      final count = ScheduledTransactionsService.lastExecutedCount;
      DebugConfig.print(
        '🚀 Startup check: Last executed scheduled transactions count=$count',
      );
      if (count > 0) {
        // Reset the counter
        ScheduledTransactionsService.lastExecutedCount = 0;

        // Show notification
        _showScheduledTransactionsNotification(count);
      }

      // ✅ Κινήσεις που δεν εκτελέστηκαν (ανεπαρκές υπόλοιπο) — διάλογος επιλογής
      _requestFailedDialogs();
    });
  }

  // ✅ ΔΙΟΡΘΩΣΗ: Παίρνουμε το userId ΕΔΩ (όχι στο initState)
  Future<void> _checkScheduledTransactions() async {
    if (!mounted || _scheduledCheckRunning) return;

    // AUD-022: offline η εκτέλεση αναβάλλεται· δεν ανοίγουμε transaction.
    if (context.read<ConnectivityService>().isConfirmedOffline) {
      DebugConfig.print(
        '📴 Periodic scheduled check skipped (offline) — defer to next check',
      );
      return;
    }

    _scheduledCheckRunning = true;
    try {
      // ✅ Safe: Το context είναι διαθέσιμο εδώ (μέσα στο callback)
      if (!mounted) return;

      final userId = context.session.userId;

      DebugConfig.print('⏰ Periodic check: Checking scheduled transactions...');

      final scheduledService = ScheduledTransactionsService();
      final executed = await scheduledService
          .checkAndExecutePendingTransactions(userId);

      if (executed.isNotEmpty) {
        DebugConfig.print(
          '✅ Periodic check: Executed ${executed.length} scheduled transactions',
        );

        if (mounted) {
          _showScheduledTransactionsNotification(executed.length);
        }
      }
    } catch (e) {
      DebugConfig.print('❌ Periodic check error: $e');
    } finally {
      _scheduledCheckRunning = false;
    }

    // AUD-046 (2Α): μετά από κάθε online έλεγχο, έλεγχος αποτυχημένων.
    if (!mounted) return;
    _requestFailedDialogs();
  }

  // ✅ ΝΕΟΣ ΜΕΘΟΔΟΣ 2: Show notification
  void _showScheduledTransactionsNotification(int count) {
    if (!mounted) return;

    AppMessenger.info(
      context,
      count == 1
          ? 'Εκτελέστηκε 1 προγραμματισμένη κίνηση'
          : 'Εκτελέστηκαν $count προγραμματισμένες κινήσεις',
      actionLabel: 'ΟΚ',
      onAction: () {},
      persist: false,
      duration: const Duration(seconds: 5),
    );
  }

  // ============================================================
  // ΑΠΟΤΥΧΗΜΕΝΕΣ ΠΡΟΓΡΑΜΜΑΤΙΣΜΕΝΕΣ ΚΙΝΗΣΕΙΣ (ανεπαρκές υπόλοιπο)
  // ============================================================
  bool _failedDialogRunning = false;

  /// AUD-046: υπάρχει εκκρεμής ροή διαλόγων αποτυχημένων.
  bool _pendingFailedDialogs = false;

  /// AUD-046: αποφυγή διπλής post-frame εισόδου στην ίδια ροή.
  bool _failedDialogsReentryScheduled = false;

  /// AUD-046 (3Α): «Κλείσιμο» αποτυχίας αναφοράς — όχι ξανά στο ίδιο session.
  final Set<String> _dismissedReferenceFailures = <String>{};

  /// AUD-046 (1Α): ασφαλής στιγμή για έναρξη ροής διαλόγων.
  bool _isSafeDialogMoment() {
    if (!mounted) return false;
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    return ScheduledCheckPolicy.canShowDialogs(
      // Χωρίς αρχική τιμή lifecycle δεν φράζουμε τη ροή (πρώτο frame).
      resumed: lifecycle == null || lifecycle == AppLifecycleState.resumed,
      locked: SessionLockService.instance.locked.value,
      obscured: SessionLockService.instance.obscured.value,
      routeIsCurrent: ModalRoute.of(context)?.isCurrent ?? false,
      onHomeTab: _selectedIndex == 0,
    );
  }

  /// AUD-046: ασφαλής συνέχιση μετά από δικό μας διάλογο (pop animation).
  bool _canContinueDialogs() {
    if (!mounted) return false;
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    return ScheduledCheckPolicy.canContinueDialogs(
      resumed: lifecycle == null || lifecycle == AppLifecycleState.resumed,
      locked: SessionLockService.instance.locked.value,
      obscured: SessionLockService.instance.obscured.value,
      onHomeTab: _selectedIndex == 0,
    );
  }

  /// AUD-046: ζητά ροή διαλόγων — τρέχει μόνο σε ασφαλή στιγμή.
  void _requestFailedDialogs() {
    if (!mounted) return;
    _pendingFailedDialogs = true;
    unawaited(_runFailedScheduledDialogs());
  }

  /// AUD-046: ζητά ροή διαλόγων και περιμένει το τέλος του frame
  /// (ασφαλές από build/layout/scroll notifications).
  void _deferFailedDialogs() {
    if (!mounted) return;
    _pendingFailedDialogs = true;
    _scheduleFailedDialogsCheck();
  }

  void _scheduleFailedDialogsCheck() {
    if (!mounted ||
        !_pendingFailedDialogs ||
        _failedDialogsReentryScheduled) {
      return;
    }
    _failedDialogsReentryScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _failedDialogsReentryScheduled = false;
      if (!mounted) return;
      unawaited(_runFailedScheduledDialogs());
    });
  }

  Future<void> _runFailedScheduledDialogs() async {
    if (!ScheduledCheckPolicy.shouldStartFlow(
      pending: _pendingFailedDialogs,
      running: _failedDialogRunning,
      safe: _isSafeDialogMoment(),
    )) {
      return;
    }

    _failedDialogRunning = true;
    // AUD-046-R1: η ροή καταναλώνει την εκκρεμότητα· νέο request όσο τρέχει
    // ξαναγράφει `_pendingFailedDialogs = true` και οδηγεί σε νέα είσοδο.
    _pendingFailedDialogs = false;
    var completedFlow = false;
    try {
      final userId = context.session.userId;
      final service = ScheduledTransactionsService();
      final failed = await service.getFailedScheduledTransactions(userId);

      var hasShownDialog = false;
      for (final tx in failed) {
        if (!mounted) return;
        final result = await _showFailedScheduledDialog(
          service,
          userId,
          tx,
          requireRouteCurrent: !hasShownDialog,
        );
        if (result == null) continue;
        if (!result) {
          // Μη ασφαλής στιγμή: η εκκρεμότητα μένει για τον επόμενο trigger.
          _pendingFailedDialogs = true;
          return;
        }
        hasShownDialog = true;
      }
      completedFlow = true;
    } catch (e) {
      DebugConfig.print('❌ Failed scheduled dialogs error: $e');
      // AUD-046-R1: η εκκρεμότητα μένει για τον επόμενο trigger (χωρίς loop).
      _pendingFailedDialogs = true;
    } finally {
      _failedDialogRunning = false;
    }

    // AUD-046-R1: νέο request κατά τη διάρκεια της ροής → νέα είσοδος.
    if (completedFlow && _pendingFailedDialogs && mounted) {
      unawaited(_runFailedScheduledDialogs());
    }
  }

  /// Επιστρέφει `null` όταν η κίνηση παραλείφθηκε (κλεισμένη αναφορά),
  /// `true` όταν ολοκληρώθηκε/κλείστηκε και `false` όταν η στιγμή δεν είναι
  /// ασφαλής (η ροή αναβάλλεται).
  Future<bool?> _showFailedScheduledDialog(
    ScheduledTransactionsService service,
    String userId,
    Map<String, dynamic> tx, {
    required bool requireRouteCurrent,
  }) async {
    final uuid = tx['uuid'] as String;
    final type = tx['type'] as String;
    final amount = parseStoredAmount(tx['amount']) ?? 0.0;
    final date = tx['date'] as DateTime;
    final reason = tx['reason'] as String?;
    final isReferenceFailure =
        TransactionReferencePolicy.isReferenceFailureReason(reason);

    // 3Α: ό,τι έκλεισε ο χρήστης δεν ξαναεμφανίζεται στο ίδιο session.
    if (!ScheduledCheckPolicy.shouldShowFailure(
      uuid: uuid,
      isReferenceFailure: isReferenceFailure,
      dismissedReferenceFailures: _dismissedReferenceFailures,
    )) {
      return null;
    }

    // AUD-046-R2: πριν το πρώτο showDialog της ροής απαιτείται πλήρης
    // ασφάλεια (και routeIsCurrent) μετά τα awaits query/accountName· μετά
    // από δικό μας διάλογο αρκεί το canContinueDialogs, γιατί το pop animation
    // κάνει την Αρχική στιγμιαία μη-current.
    bool canOpenDialog() => requireRouteCurrent
        ? _isSafeDialogMoment()
        : _canContinueDialogs();
    if (!canOpenDialog()) return false;

    final accountName = await service.getAccountName(
      userId,
      tx['account_id'] as String,
    );
    if (!mounted) return false;
    if (!canOpenDialog()) return false;

    final typeLabel = type == 'transfer' ? 'Η μεταφορά' : 'Το έξοδο';
    final dateStr = '${date.day}/${date.month}/${date.year}';
    final referenceText = isReferenceFailure
        ? '${TransactionReferencePolicy.failureMessage(reason)} '
              'Διαγράψτε την και καταχωρίστε την ξανά με ενεργή '
              'κατηγορία/υποκατηγορία.'
        : '';
    final message = isReferenceFailure
        ? '$typeLabel ${CurrencyFormatter.format(amount)} από «$accountName» με '
              'ημερομηνία εκτέλεσης $dateStr δεν εκτελέστηκε. $referenceText'
        : '$typeLabel ${CurrencyFormatter.format(amount)} από «$accountName» με '
              'ημερομηνία εκτέλεσης $dateStr δεν εκτελέστηκε λόγω '
              'ανεπαρκούς υπολοίπου.';

    final brightness = Theme.of(context).brightness;

    // ✅ Ο διάλογος ΔΕΝ κλείνει χωρίς απόφαση: μόνο Διαγραφή ή Επαναπρογραμματισμός.
    // Το «Πίσω» στον επιλογέα ημερομηνίας και κάθε αποτυχία εγγραφής
    // επαναφέρουν το διάλογο, μέχρι να ολοκληρωθεί μία από τις δύο επιλογές.
    while (mounted) {
      if (!_canContinueDialogs()) return false;

      final choice = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => PopScope(
          canPop: false,
          child: AlertDialog(
            title: Row(
              children: [
                ExcludeSemantics(
                  child: Icon(
                    Icons.warning_amber_rounded,
                    color: ColorsUI.getWarning(brightness),
                    size: 28,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(child: Text('Η κίνηση δεν εκτελέστηκε')),
              ],
            ),
            content: Text(
              isReferenceFailure
                  ? '$message\n\nΟ επαναπρογραμματισμός δεν διορθώνει το '
                        'πρόβλημα· η κίνηση πρέπει να καταχωρηθεί ξανά.'
                  : '$message\n\nΠρέπει να επιλέξετε τι θα γίνει.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, 'delete'),
                child: const Text('Διαγραφή'),
              ),
              if (isReferenceFailure)
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, 'close'),
                  child: const Text('Κλείσιμο'),
                )
              else
                ElevatedButton(
                  onPressed: () => Navigator.pop(dialogContext, 'reschedule'),
                  child: const Text('Επαναπρογραμματισμός'),
                ),
            ],
          ),
        ),
      );

      if (!mounted) return false;

      try {
        if (choice == 'delete') {
          // AUD-022: η ακύρωση είναι online-only — το reschedule παραμένει.
          if (context.read<ConnectivityService>().isConfirmedOffline) {
            AppMessenger.info(
              context,
              MessagePolicy.scheduledCancelNeedsConnection,
            );
            continue;
          }

          final outcome = await service.cancelScheduledTransaction(
            userId,
            uuid,
          );
          if (!mounted) return false;

          switch (outcome) {
            case ScheduledCancelOutcome.cancelled:
              AppMessenger.success(context, 'Η κίνηση διαγράφηκε');
              return true;
            case ScheduledCancelOutcome.alreadyExecuted:
              AppMessenger.info(
                context,
                'Η κίνηση έχει ήδη εκτελεστεί και δεν μπορεί να διαγραφεί.',
              );
              return true;
            case ScheduledCancelOutcome.alreadyCancelled:
              AppMessenger.info(context, 'Η κίνηση έχει ήδη ακυρωθεί.');
              return true;
            case ScheduledCancelOutcome.notFound:
              AppMessenger.info(context, 'Η κίνηση δεν βρέθηκε.');
              return true;
            case ScheduledCancelOutcome.inconsistentPair:
              AppMessenger.error(
                context,
                'Η μεταφορά δεν είναι συνεπής· δεν έγινε καμία αλλαγή.',
              );
              return true;
          }
        }

        if (choice == 'close') {
          // 3Α: «Κλείσιμο» αποτυχίας αναφοράς — όχι ξανά στο ίδιο session.
          _dismissedReferenceFailures.add(uuid);
          return true;
        }

        if (choice == 'reschedule') {
          if (!_canContinueDialogs()) return false;

          // AUD-045: online-only — guard πριν το date picker.
          if (context.read<ConnectivityService>().isConfirmedOffline) {
            AppMessenger.info(
              context,
              MessagePolicy.scheduledRescheduleNeedsConnection,
            );
            continue;
          }

          final now = DateTime.now();
          final tomorrow = DateTime(now.year, now.month, now.day + 1);

          final picked = await showDatePicker(
            context: context,
            initialDate: tomorrow,
            firstDate: tomorrow, // ✅ μόνο μελλοντική ημερομηνία
            lastDate: DateTime(now.year + 5, now.month, now.day),
            helpText: 'Νέα ημερομηνία εκτέλεσης',
            cancelText: 'Πίσω',
            confirmText: 'Επιλογή',
          );

          if (!mounted) return false;
          if (picked == null) continue; // «Πίσω»: ξαναδείχνουμε το διάλογο

          ScheduledRescheduleOutcome? result;
          try {
            result = await awaitOnlineOutcome<ScheduledRescheduleOutcome>(
              service.rescheduleFailedTransaction(userId, uuid, picked),
              timeout: TransactionWritePolicy.onlineTimeout,
            );
          } on FirebaseException catch (error) {
            DebugConfig.print('❌ Failed scheduled reschedule: ${error.code}');
            if (!mounted) return false;
            switch (UserDocPolicy.writeErrorKind(error.code)) {
              case WriteErrorKind.offline:
                AppMessenger.error(
                  context,
                  MessagePolicy.scheduledRescheduleNeedsConnection,
                );
              case WriteErrorKind.denied:
                AppMessenger.error(context, MessagePolicy.writeDenied);
              case WriteErrorKind.other:
                AppMessenger.error(context, MessagePolicy.writeUnconfirmed);
            }
            continue;
          }

          if (!mounted) return false;

          if (result == null) {
            AppMessenger.error(context, MessagePolicy.writeUnconfirmed);
            continue;
          }

          switch (result) {
            case ScheduledRescheduleOutcome.rescheduled:
              final newDateStr =
                  '${picked.day.toString().padLeft(2, '0')}/'
                  '${picked.month.toString().padLeft(2, '0')}/'
                  '${picked.year}';
              AppMessenger.success(
                context,
                MessagePolicy.scheduledRescheduledFor(newDateStr),
              );
              return true;
            case ScheduledRescheduleOutcome.notFound:
              AppMessenger.info(context, MessagePolicy.scheduledNotFound);
              return true;
            case ScheduledRescheduleOutcome.alreadyExecuted:
              AppMessenger.info(
                context,
                MessagePolicy.scheduledRescheduleAlreadyExecuted,
              );
              return true;
            case ScheduledRescheduleOutcome.alreadyCancelled:
              AppMessenger.info(
                context,
                MessagePolicy.scheduledAlreadyCancelled,
              );
              return true;
            case ScheduledRescheduleOutcome.notFailed:
              AppMessenger.info(context, MessagePolicy.scheduledNotFailed);
              return true;
            case ScheduledRescheduleOutcome.inconsistentPair:
              AppMessenger.error(
                context,
                MessagePolicy.scheduledInconsistentPair,
              );
              return true;
            case ScheduledRescheduleOutcome.notFuture:
              AppMessenger.info(context, MessagePolicy.scheduledNotFuture);
              continue;
          }
        }
      } on ScheduledReferenceFailureException catch (e) {
        if (!mounted) return false;
        AppMessenger.info(
          context,
          '${TransactionReferencePolicy.failureMessage(e.reason)} '
          'Διαγράψτε την κίνηση και καταχωρίστε την ξανά.',
        );
        return true;
      } catch (e) {
        DebugConfig.print('❌ Failed scheduled action error: $e');
        if (!mounted) return false;
        AppMessenger.error(context, MessagePolicy.actionError('ενέργειας'));
        // Χωρίς return: ο διάλογος εμφανίζεται ξανά μέχρι να γίνει επιτυχής επιλογή
      }
    }
    return false;
  }

  void _onTabTap(int index) {
    if (index >= _icons.length) return;
    if (index == _selectedIndex) {
      return; // ✅ αν είμαστε ήδη εκεί, μην κάνεις τίποτα
    }

    // ✅ Κρατάμε το jump (tap) αλλά ΔΕΝ κάνουμε setState εδώ
    _pageController.jumpToPage(index);
  }

  void _onPageChanged(int index) {
    if (!mounted) return;
    if (index == _selectedIndex) return; // ✅ αποφυγή άσκοπου rebuild

    DebugConfig.print('📖 Page changed to index=$index (${_tabNames[index]})');
    // ✅ ΜΟΝΟ εδώ ενημερώνουμε state (καλύπτει και swipe και tap)
    setState(() => _selectedIndex = index);

    AccessibilityService.announcePolite('Άνοιξε: ${_tabNames[index]}');

    // AUD-046: επιστροφή στην «Αρχική» με εκκρεμή ροή αποτυχημένων.
    if (index == 0) {
      _deferFailedDialogs();
    }
  }

  @override
  Widget build(BuildContext context) {
    // AUD-046: μετά από rebuild (π.χ. αλλαγή isCurrent της διαδρομής),
    // δοκίμασε ξανά με ασφαλή post-frame είσοδο αν υπάρχει εκκρεμότητα.
    if (_pendingFailedDialogs) {
      _scheduleFailedDialogsCheck();
    }

    final pages = <Widget>[
      GeneralViewPage(initialLayout: widget.initialChartLayout),
      TransactionEntryPage(onGoToAccounts: () => _onTabTap(2)),
      const AccountsPage(),
      const ScheduledTransactionsPage(),
      const CalendarPage(),
      const BudgetPage(),
      const OptionsPage(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(_tabNames[_selectedIndex]),
        centerTitle: true,
        elevation: 0,
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 12),
            child: Center(child: OfflineAppBarChip()),
          ),
        ],
      ),

      // ✅ Smooth swipe με BouncingScrollPhysics
      body: Column(
        children: [
          const OfflineRejectedBanner(),
          Expanded(
            child: PageView(
              controller: _pageController,
              onPageChanged: _onPageChanged,
              physics: const BouncingScrollPhysics(),
              children: pages,
            ),
          ),
        ],
      ),

      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Theme.of(context).colorScheme.primary,
              Theme.of(context).colorScheme.secondary.withValues(alpha: 0.88),
            ],
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: _onTabTap,
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.transparent,
          selectedItemColor: Theme.of(context).colorScheme.onPrimary,
          unselectedItemColor: Theme.of(
            context,
          ).colorScheme.onPrimary.withValues(alpha: 0.6),
          showSelectedLabels: false,
          showUnselectedLabels: false,
          iconSize: 28,
          elevation: 0,
          items: List.generate(_icons.length, (i) {
            return BottomNavigationBarItem(
              icon: Icon(_icons[i]),
              label: _tabNames[i],
            );
          }),
        ),
      ),
    );
  }
}
