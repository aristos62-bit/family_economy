import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:family_economy/core/accessibility/accessibility_service.dart';
import 'package:family_economy/core/messaging/app_messenger.dart';
import 'package:family_economy/core/services/connectivity_service.dart';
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
import 'package:family_economy/core/utils/transaction_reference_policy.dart';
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

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0;

  // ✅ PageController για swipe functionality
  late final PageController _pageController;

  // ✅ Timer για periodic check
  Timer? _scheduledCheckTimer;

  // AUD-022: αποφυγή παράλληλων ελέγχων (timer + startup/χειροκίνητος)
  bool _scheduledCheckRunning = false;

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

    // ✅ Timer για scheduled transactions check
    _scheduledCheckTimer = Timer.periodic(
      const Duration(hours: 1),
      (_) => _checkScheduledTransactions(),
    );

    // ✅ ΠΡΟΣΘΗΚΗ: Κλήση για startup executions check
    _checkStartupExecutions();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _scheduledCheckTimer?.cancel();
    super.dispose();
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
      unawaited(_showFailedScheduledDialogs());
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

  Future<void> _showFailedScheduledDialogs() async {
    if (!mounted || _failedDialogRunning) return;
    _failedDialogRunning = true;

    try {
      final userId = context.session.userId;
      final service = ScheduledTransactionsService();
      final failed = await service.getFailedScheduledTransactions(userId);

      for (final tx in failed) {
        if (!mounted) return;
        await _showFailedScheduledDialog(service, userId, tx);
      }
    } catch (e) {
      DebugConfig.print('❌ Failed scheduled dialogs error: $e');
    } finally {
      _failedDialogRunning = false;
    }
  }

  Future<void> _showFailedScheduledDialog(
    ScheduledTransactionsService service,
    String userId,
    Map<String, dynamic> tx,
  ) async {
    final type = tx['type'] as String;
    final amount = parseStoredAmount(tx['amount']) ?? 0.0;
    final date = tx['date'] as DateTime;
    final accountName = await service.getAccountName(
      userId,
      tx['account_id'] as String,
    );
    if (!mounted) return;

    final typeLabel = type == 'transfer' ? 'Η μεταφορά' : 'Το έξοδο';
    final dateStr = '${date.day}/${date.month}/${date.year}';
    final reason = tx['reason'] as String?;
    final isReferenceFailure =
        TransactionReferencePolicy.isReferenceFailureReason(reason);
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
    final uuid = tx['uuid'] as String;

    // ✅ Ο διάλογος ΔΕΝ κλείνει χωρίς απόφαση: μόνο Διαγραφή ή Επαναπρογραμματισμός.
    // Το «Πίσω» στον επιλογέα ημερομηνίας και κάθε αποτυχία εγγραφής
    // επαναφέρουν το διάλογο, μέχρι να ολοκληρωθεί μία από τις δύο επιλογές.
    while (mounted) {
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

      if (!mounted) return;

      try {
        if (choice == 'delete') {
          // AUD-022: η ακύρωση είναι online-only — το reschedule παραμένει.
          if (context.read<ConnectivityService>().isConfirmedOffline) {
            AppMessenger.info(
              context,
              'Η διαγραφή απαιτεί σύνδεση. Μπορείτε να επαναπρογραμματίσετε.',
            );
            continue;
          }

          final outcome = await service.cancelScheduledTransaction(
            userId,
            uuid,
          );
          if (!mounted) return;

          switch (outcome) {
            case ScheduledCancelOutcome.cancelled:
              AppMessenger.success(context, 'Η κίνηση διαγράφηκε');
              return;
            case ScheduledCancelOutcome.alreadyExecuted:
              AppMessenger.info(
                context,
                'Η κίνηση έχει ήδη εκτελεστεί και δεν μπορεί να διαγραφεί.',
              );
              return;
            case ScheduledCancelOutcome.alreadyCancelled:
              AppMessenger.info(context, 'Η κίνηση έχει ήδη ακυρωθεί.');
              return;
            case ScheduledCancelOutcome.notFound:
              AppMessenger.info(context, 'Η κίνηση δεν βρέθηκε.');
              return;
            case ScheduledCancelOutcome.inconsistentPair:
              AppMessenger.error(
                context,
                'Η μεταφορά δεν είναι συνεπής· δεν έγινε καμία αλλαγή.',
              );
              return;
          }
        }

        if (choice == 'close') return;

        if (choice == 'reschedule') {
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

          if (!mounted) return;
          if (picked == null) continue; // «Πίσω»: ξαναδείχνουμε το διάλογο

          await service.rescheduleFailedTransaction(userId, uuid, picked);
          if (!mounted) return;

          final newDateStr = '${picked.day}/${picked.month}/${picked.year}';
          AppMessenger.success(
            context,
            'Η κίνηση προγραμματίστηκε για $newDateStr',
          );
          return;
        }
      } on ScheduledReferenceFailureException catch (e) {
        if (!mounted) return;
        AppMessenger.info(
          context,
          '${TransactionReferencePolicy.failureMessage(e.reason)} '
          'Διαγράψτε την κίνηση και καταχωρίστε την ξανά.',
        );
        return;
      } catch (e) {
        DebugConfig.print('❌ Failed scheduled action error: $e');
        if (!mounted) return;
        AppMessenger.error(context, 'Η ενέργεια απέτυχε. Δοκιμάστε ξανά.');
        // Χωρίς return: ο διάλογος εμφανίζεται ξανά μέχρι να γίνει επιτυχής επιλογή
      }
    }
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
  }

  @override
  Widget build(BuildContext context) {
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
