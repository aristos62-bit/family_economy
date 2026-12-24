// ============================================================
// FILE: calendar_page.dart
// Path: lib/presentation/screens/calendar/calendar_page.dart
// Ρόλος: Ημερολόγιο με real-time ενημέρωση εσόδων/εξόδων
// ============================================================

import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:family_economy/core/accessibility/accessibility_service.dart';
import 'package:family_economy/core/theme/ui_tokens.dart';
import 'package:family_economy/core/utils/currency_formatter.dart';
import 'package:family_economy/core/utils/debug_config.dart';
import 'package:family_economy/core/utils/message_policy.dart';
import 'package:family_economy/core/utils/movement_sum_policy.dart';
import 'package:family_economy/core/utils/period_lease_policy.dart';
import 'package:family_economy/core/utils/write_outcome.dart';

import 'package:family_economy/providers/transactions_provider.dart';
import 'package:family_economy/providers/categories_provider.dart';
import 'package:family_economy/providers/accounts_provider.dart';

// ✅ Notifications
import 'package:family_economy/models/notification_model.dart';
import 'package:family_economy/providers/notifications_provider.dart';
import 'package:family_economy/core/widgets/notifications_list_widget.dart';
import 'package:family_economy/core/widgets/notification_edit_dialog.dart';

class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  late DateTime _selectedMonth;
  DateTime? _selectedDay;

  int _monthLoadSeq = 0;

  /// E118: lease του τρέχοντος μήνα — κρατά έναν μόνο listener.
  PeriodLease? _periodLease;

  @override
  void initState() {
    super.initState();
    _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
    _selectedDay = null;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      AccessibilityService.announceAfterFirstFrame(
        context,
        'Ημερολόγιο ${_getMonthYearText(_selectedMonth)}',
      );

      _loadMonthData();
    });
  }

  @override
  void dispose() {
    _periodLease?.release();
    super.dispose();
  }

  Future<void> _loadMonthData() async {
    if (!mounted) return;

    final int seq = ++_monthLoadSeq;
    final month = _selectedMonth;

    await context.read<CategoriesProvider>().firstLoad;

    if (!mounted || seq != _monthLoadSeq) return;

    final transactionsProvider = context.read<TransactionsProvider>();

    final startDate = DateTime(month.year, month.month, 1);
    final endDate = DateTime(month.year, month.month + 1, 1);

    final periodKey = _getPeriodKey(month);

    if (_periodLease?.key == periodKey) {
      await transactionsProvider.loadPeriod(periodKey, startDate, endDate);
    } else {
      _periodLease?.release();
      _periodLease = transactionsProvider.retainPeriod(
        periodKey,
        startDate,
        endDate,
      );
    }
  }

  String _getPeriodKey(DateTime month) {
    return '${month.year}-${month.month.toString().padLeft(2, '0')}';
  }

  String _getMonthYearText(DateTime month) {
    const monthNames = [
      'Ιανουάριος',
      'Φεβρουάριος',
      'Μάρτιος',
      'Απρίλιος',
      'Μάιος',
      'Ιούνιος',
      'Ιούλιος',
      'Αύγουστος',
      'Σεπτέμβριος',
      'Οκτώβριος',
      'Νοέμβριος',
      'Δεκέμβριος',
    ];
    return '${monthNames[month.month - 1]} ${month.year}';
  }

  void _previousMonth() {
    setState(() {
      _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month - 1);
      _selectedDay = null;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadMonthData();
    });

    AccessibilityService.announcePolite(_getMonthYearText(_selectedMonth));
  }

  void _nextMonth() {
    setState(() {
      _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1);
      _selectedDay = null;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadMonthData();
    });

    AccessibilityService.announcePolite(_getMonthYearText(_selectedMonth));
  }

  void _onDaySelected(DateTime day) {
    setState(() {
      _selectedDay = day;
    });

    final dateLabel = AccessibilityService.dateLabel(day);
    AccessibilityService.announcePolite('Επιλέχθηκε: $dateLabel');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ColorsUI.getBackground(context.brightness),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isTablet = constraints.maxWidth >= 600;
          final isDesktop = constraints.maxWidth >= 1200;

          return SafeArea(
            child: Column(
              children: [
                _buildMonthHeader(context),
                _buildWeekdayHeaders(context),

                Expanded(
                  child: Consumer2<TransactionsProvider, CategoriesProvider>(
                    builder:
                        (context, transactionsProvider, categoriesProvider, _) {
                          if (categoriesProvider.isLoading &&
                              !categoriesProvider.hasSubcategoriesLoaded) {
                            return Semantics(
                              liveRegion: true,
                              label:
                                  'Φόρτωση ημερολογίου. Παρακαλώ περιμένετε.',
                              excludeSemantics: true,
                              child: const Center(
                                child: ExcludeSemantics(
                                  child: CircularProgressIndicator(),
                                ),
                              ),
                            );
                          }

                          final periodKey = _getPeriodKey(_selectedMonth);
                          final transactions = transactionsProvider
                              .getTransactionsForPeriod(periodKey);

                          final categoryTypes = <String, String>{};
                          for (final category
                              in categoriesProvider.allCategories) {
                            categoryTypes[category.uuid] = category.type;
                          }

                          final dayTotalsMap = _buildDayTotalsMap(
                            transactions,
                            categoryTypes,
                          );

                          return Column(
                            children: [
                              Expanded(
                                child: _buildCalendarGridWithTotals(
                                  context,
                                  isTablet,
                                  isDesktop,
                                  dayTotalsMap,
                                ),
                              ),
                            ],
                          );
                        },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildMonthHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            ColorsUI.getPrimary(context.brightness),
            ColorsUI.getSecondary(context.brightness).withValues(alpha: 0.88),
          ],
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          AccessibilityService.accessibleButton(
            label: 'Προηγούμενος μήνας',
            hint: 'Μεταβείτε στον προηγούμενο μήνα',
            onPressed: _previousMonth,
            child: Icon(
              Icons.chevron_left_rounded,
              size: 32,
              color: ColorsUI.getOnPrimary(context.brightness),
            ),
          ),

          Semantics(
            label: 'Μήνας: ${_getMonthYearText(_selectedMonth)}',
            header: true,
            child: Text(
              _getMonthYearText(_selectedMonth),
              style: TypographyUI.headlineMedium(Theme.of(context).brightness)
                  .copyWith(
                    color: ColorsUI.getOnPrimary(Theme.of(context).brightness),
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),

          AccessibilityService.accessibleButton(
            label: 'Επόμενος μήνας',
            hint: 'Μεταβείτε στον επόμενο μήνα',
            onPressed: _nextMonth,
            child: Icon(
              Icons.chevron_right_rounded,
              size: 32,
              color: ColorsUI.getOnPrimary(context.brightness),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeekdayHeaders(BuildContext context) {
    const weekdays = ['Δε', 'Τρ', 'Τε', 'Πε', 'Πα', 'Σα', 'Κυ'];

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      color: ColorsUI.getSurface(context.brightness),
      child: Row(
        children: weekdays.map((day) {
          return Expanded(
            child: ExcludeSemantics(
              child: Center(
                child: Text(
                  day,
                  style: TypographyUI.labelLarge(Theme.of(context).brightness)
                      .copyWith(
                        color: ColorsUI.getTextSecondary(
                          Theme.of(context).brightness,
                        ),
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildCalendarGridWithTotals(
    BuildContext context,
    bool isTablet,
    bool isDesktop,
    Map<String, _DayData> dayTotalsMap,
  ) {
    final firstDayOfMonth = DateTime(
      _selectedMonth.year,
      _selectedMonth.month,
      1,
    );
    final lastDayOfMonth = DateTime(
      _selectedMonth.year,
      _selectedMonth.month + 1,
      0,
    );

    final startWeekday = firstDayOfMonth.weekday - 1;

    final totalDays = lastDayOfMonth.day;
    final totalCells = ((startWeekday + totalDays) / 7).ceil() * 7;

    return GridView.builder(
      padding: const EdgeInsets.all(8),
      physics: const BouncingScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        mainAxisSpacing: 4,
        crossAxisSpacing: 4,
        childAspectRatio: isDesktop ? 1.2 : (isTablet ? 1.0 : 0.75),
      ),
      itemCount: totalCells,
      itemBuilder: (context, index) {
        final dayNumber = index - startWeekday + 1;

        if (index < startWeekday) {
          return const SizedBox.shrink();
        }

        if (dayNumber > totalDays) {
          return const SizedBox.shrink();
        }

        final currentDay = DateTime(
          _selectedMonth.year,
          _selectedMonth.month,
          dayNumber,
        );

        final today = _dateOnly(DateTime.now());

        final isToday = _isSameDay(currentDay, today);
        final isSelected =
            _selectedDay != null && _isSameDay(currentDay, _selectedDay!);

        final isFutureDay = currentDay.isAfter(today);

        final key = _dateKey(currentDay);
        final dayData =
            dayTotalsMap[key] ?? _DayData(income: 0.0, expense: 0.0);

        return _buildDayCell(
          context,
          currentDay,
          dayNumber,
          isToday,
          isSelected,
          isFutureDay,
          dayData,
        );
      },
    );
  }

  Widget _buildDayCell(
    BuildContext context,
    DateTime day,
    int dayNumber,
    bool isToday,
    bool isSelected,
    bool isFutureDay,
    _DayData dayData,
  ) {
    final hasIncome = dayData.income > 0;
    final hasExpense = dayData.expense > 0;
    final balance = dayData.income - dayData.expense;

    // ✅ Πάρε όλες τις υπενθυμίσεις της ημέρας μία φορά
    final allNotifications = context
        .watch<NotificationsProvider>()
        .getNotificationsForDate(day);

    // 1️⃣ Χωρίζουμε απλά & recurring
    final normalNotifications = allNotifications
        .where((n) => !n.isRecurring)
        .toList();

    final recurringNotifications = allNotifications
        .where((n) => n.isRecurring)
        .toList();

    // 2️⃣ Από τα recurring κρατάμε ΜΟΝΟ το επόμενο (αν υπάρχει)
    NotificationModel? nextRecurring;

    if (recurringNotifications.isNotEmpty) {
      recurringNotifications.sort(
        (a, b) => a.scheduledFor.compareTo(b.scheduledFor),
      );

      nextRecurring = recurringNotifications.firstWhere(
        (n) => !n.scheduledFor.isBefore(_dateOnly(DateTime.now())),
        orElse: () => recurringNotifications.first,
      );
    }

    // 3️⃣ Τελική λίστα που θα εμφανιστεί στο ημερολόγιο
    final visibleNotifications = [...normalNotifications, ?nextRecurring];

    final notificationsCount = visibleNotifications.length;
    final hasRecurring = nextRecurring != null;

    final dateLabel = AccessibilityService.dateLabel(day);
    String accessibilityLabel = dateLabel;

    if (isToday) {
      accessibilityLabel += ', Σήμερα';
    }

    if (hasIncome || hasExpense) {
      accessibilityLabel +=
          ', Έσοδα: ${CurrencyFormatter.format(dayData.income)}, '
          'Έξοδα: ${CurrencyFormatter.format(dayData.expense)}, '
          'Διαφορά: ${CurrencyFormatter.format(balance)}';
    } else {
      accessibilityLabel += ', Καμία κίνηση';
    }

    // ✅ NEW: accessibility για υπενθυμίσεις
    // ✅ accessibility για υπενθυμίσεις
    if (notificationsCount > 0) {
      accessibilityLabel += ', Υπενθυμίσεις: $notificationsCount';
      if (hasRecurring) {
        accessibilityLabel += ', Περιλαμβάνει επαναλαμβανόμενη υπενθύμιση';
      }
    }

    return AccessibilityService.accessibleButton(
      label: accessibilityLabel,
      hint: isSelected ? 'Επιλεγμένη ημέρα' : 'Πατήστε για λεπτομέρειες',
      enabled: true,
      onPressed: () {
        _onDaySelected(day);
        _showDayDetailsDialog(day);
      },
      child: Container(
        decoration: BoxDecoration(
          color: _getDayCellColor(context, isToday, isSelected, isFutureDay),
          borderRadius: BorderRadius.circular(8),
          border: isToday
              ? Border.all(
                  color: ColorsUI.getPrimary(context.brightness),
                  width: 2,
                )
              : null,
        ),
        child: Stack(
          children: [
            Positioned(
              top: 4,
              left: 4,
              right: 4,
              child: Text(
                dayNumber.toString(),
                style: TypographyUI.titleMedium(Theme.of(context).brightness)
                    .copyWith(
                      color: isFutureDay
                          ? ColorsUI.getTextSecondary(
                              Theme.of(context).brightness,
                            ).withValues(alpha: 0.5)
                          : (isSelected || isToday)
                          ? ColorsUI.getPrimary(Theme.of(context).brightness)
                          : ColorsUI.getTextPrimary(
                              Theme.of(context).brightness,
                            ),
                      fontWeight: isToday ? FontWeight.w700 : FontWeight.w600,
                    ),
                textAlign: TextAlign.center,
              ),
            ),

            // ✅ Recurring indicator στη μέση (κάτω από τον αριθμό ημέρας)
            if (hasRecurring)
              Positioned(
                top: 26,
                left: 0,
                right: 0,
                child: ExcludeSemantics(
                  child: Center(
                    child: Icon(
                      Icons.repeat,
                      size: 16,
                      color: ColorsUI.getWarning(context.brightness),
                    ),
                  ),
                ),
              ),

            if (!isFutureDay && (hasIncome || hasExpense))
              Positioned(
                top: 2,
                left: 2,
                child: ExcludeSemantics(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (hasIncome)
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: ColorsUI.getIncomeColor(context.brightness),
                            shape: BoxShape.circle,
                          ),
                        ),
                      if (hasIncome && hasExpense) const SizedBox(width: 2),
                      if (hasExpense)
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: ColorsUI.getExpenseColor(context.brightness),
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            // ✅ Μπλε τελεία notifications (πάνω δεξιά)
            if (notificationsCount > 0)
              Positioned(
                top: 2,
                right: 2,
                child: ExcludeSemantics(
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: ColorsUI.getInfo(context.brightness),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),

            if (!isFutureDay && (hasIncome || hasExpense))
              Positioned(
                bottom: 4,
                left: 0,
                right: 0,
                child: ExcludeSemantics(
                  child: Align(
                    alignment: Alignment.center,
                    child: Text(
                      CurrencyFormatter.format(balance, decimalDigits: 0),
                      style:
                          TypographyUI.bodySmall(
                            Theme.of(context).brightness,
                          ).copyWith(
                            color: balance >= 0
                                ? ColorsUI.getIncomeColor(
                                    Theme.of(context).brightness,
                                  )
                                : ColorsUI.getExpenseColor(
                                    Theme.of(context).brightness,
                                  ),
                            fontWeight: FontWeight.w700,
                            fontSize: 11,
                          ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Color _getDayCellColor(
    BuildContext context,
    bool isToday,
    bool isSelected,
    bool isFutureDay,
  ) {
    if (isFutureDay) {
      return ColorsUI.getSurface(context.brightness).withValues(alpha: 0.3);
    }

    if (isSelected) {
      return ColorsUI.getPrimary(context.brightness).withValues(alpha: 0.15);
    }

    if (isToday) {
      return ColorsUI.getPrimary(context.brightness).withValues(alpha: 0.08);
    }

    return ColorsUI.getSurface(context.brightness);
  }
  // ============================================================
  // HELPER METHODS
  // ============================================================

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  String _dateKey(DateTime d) {
    return '${d.year.toString().padLeft(4, '0')}-'
        '${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
  }

  Map<String, _DayData> _buildDayTotalsMap(
    List<TransactionModel> transactions,
    Map<String, String> categoryTypes,
  ) {
    // SPoT: ημερήσιο άθροισμα ανά είδος (doc kind, ορατός κατάλογος).
    final totals = MovementSumPolicy.byDay(
      transactions,
      MovementSumPolicy.optionsFor(
        MovementSurface.calendarMonth,
        catalog: categoryTypes.keys.toSet(),
      ),
    );

    return <String, _DayData>{
      for (final entry in totals.entries)
        _dateKey(entry.key): _DayData(
          income: entry.value.grossOf(MovementKind.income),
          expense: entry.value.grossOf(MovementKind.expense),
        ),
    };
  }

  DateTime _dateOnly(DateTime d) {
    return DateTime(d.year, d.month, d.day);
  }

  // ============================================================
  // SHOW DAY DETAILS DIALOG
  // ============================================================

  void _showDayDetailsDialog(DateTime day) {
    final today = _dateOnly(DateTime.now());
    final isPastDay = day.isBefore(today);

    // ✅ Παίρνουμε τα δεδομένα ΕΔΩ (έξω από το dialog) όπου έχουμε πρόσβαση στους providers
    final transactionsProvider = context.read<TransactionsProvider>();
    final categoriesProvider = context.read<CategoriesProvider>();
    final notificationsProvider = context.read<NotificationsProvider>();
    final accountsProvider = context.read<AccountsProvider>();

    final periodKey = _getPeriodKey(_selectedMonth);
    final transactions = transactionsProvider.getTransactionsForPeriod(
      periodKey,
    );

    final categoryTypes = <String, String>{};
    for (final category in categoriesProvider.allCategories) {
      categoryTypes[category.uuid] = category.type;
    }

    // ✅ SPoT: κινήσεις της ημέρας ανά είδος doc (χωρίς transfers)
    final dayTransactions = MovementSumPolicy.filter(
      transactions.where((tx) => _isSameDay(tx.date, day)),
      MovementSumPolicy.optionsFor(
        MovementSurface.calendarMonth,
        catalog: categoryTypes.keys.toSet(),
      ),
    );

    DebugConfig.print(
      '📅 [CALENDAR] Day $day: ${dayTransactions.length} transactions (excl. transfers)',
    );

    final incomeTransactions = dayTransactions
        .where(
          (tx) => MovementSumPolicy.kindOf(tx) == MovementKind.income,
        )
        .toList();

    final expenseTransactions = dayTransactions
        .where(
          (tx) => MovementSumPolicy.kindOf(tx) == MovementKind.expense,
        )
        .toList();

    DebugConfig.print(
      '📅 [CALENDAR] Income: ${incomeTransactions.length}, Expense: ${expenseTransactions.length}',
    );

    final dayTotalsMap = _buildDayTotalsMap(transactions, categoryTypes);
    final dayKey = _dateKey(day);
    final dayData = dayTotalsMap[dayKey] ?? _DayData(income: 0.0, expense: 0.0);

    final dayNotifications = notificationsProvider.getNotificationsForDate(day);

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) => _DayDetailsDialog(
        day: day,
        isPastDay: isPastDay,
        dayData: dayData,
        incomeTransactions: incomeTransactions,
        expenseTransactions: expenseTransactions,
        categoriesProvider: categoriesProvider,
        accountsProvider: accountsProvider,
        dayNotifications: dayNotifications,
        notificationsProvider: notificationsProvider, // ✅ Περνάμε τον provider
      ),
    );
  }
}

// ============================================================
// HELPER CLASSES
// ============================================================

class _DayData {
  final double income;
  final double expense;

  _DayData({required this.income, required this.expense});
}

// ============================================================
// DAY DETAILS DIALOG (with expandable notifications)
// ============================================================

class _DayDetailsDialog extends StatefulWidget {
  final DateTime day;
  final bool isPastDay;
  final _DayData dayData;
  final List<TransactionModel> incomeTransactions;
  final List<TransactionModel> expenseTransactions;
  final CategoriesProvider categoriesProvider;
  final AccountsProvider accountsProvider;
  final List<NotificationModel> dayNotifications;
  final NotificationsProvider notificationsProvider;

  const _DayDetailsDialog({
    required this.day,
    required this.isPastDay,
    required this.dayData,
    required this.incomeTransactions,
    required this.expenseTransactions,
    required this.categoriesProvider,
    required this.accountsProvider,
    required this.dayNotifications,
    required this.notificationsProvider,
  });

  @override
  State<_DayDetailsDialog> createState() => _DayDetailsDialogState();
}

class _DayDetailsDialogState extends State<_DayDetailsDialog>
    with SingleTickerProviderStateMixin {
  bool _showNotifications = false;
  late AnimationController _animationController;
  late Animation<double> _heightAnimation;
  late List<NotificationModel> _currentNotifications;
  String? _notice;
  MessageKind _noticeKind = MessageKind.info;
  final GlobalKey _noticeKey = GlobalKey();

  void _clearNotice() {
    if (!mounted || _notice == null) return;
    setState(() {
      _notice = null;
    });
  }

  void _showNotice(String message, MessageKind kind) {
    if (!mounted) return;
    setState(() {
      _notice = message;
      _noticeKind = kind;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final noticeContext = _noticeKey.currentContext;
      if (noticeContext == null) return;
      Scrollable.ensureVisible(
        noticeContext,
        duration: const Duration(milliseconds: 250),
        alignment: 1.0,
      );
    });
  }

  /// E171: ενιαία inline εμφάνιση έκβασης εγγραφής υπενθύμισης.
  ///
  /// Προτεραιότητα: partial/denied/failed → error· αλλιώς τοπική αποτυχία
  /// προγραμματισμού → warning· αλλιώς queued → info (ή warning Web)· αλλιώς
  /// confirmed → επιτυχία. Χωρίς `AppMessenger` (E170 guard).
  void _showOutcomeNotice({
    required WriteOutcomeResult result,
    required bool localScheduleFailed,
    required String failureAction,
    required String successMessage,
  }) {
    if (!mounted) return;

    if (result.partial) {
      const message = MessagePolicy.writeUnconfirmed;
      _showNotice(message, MessageKind.error);
      AccessibilityService.announceError(message);
      return;
    }

    switch (result.outcome) {
      case WriteOutcome.denied:
        const message = MessagePolicy.writeDenied;
        _showNotice(message, MessageKind.error);
        AccessibilityService.announceError(message);
        return;
      case WriteOutcome.failed:
        final message = MessagePolicy.actionError(failureAction);
        _showNotice(message, MessageKind.error);
        AccessibilityService.announceError(message);
        return;
      case WriteOutcome.queued:
        if (localScheduleFailed) break;
        final message = MessagePolicy.queuedMessage(
          isWeb: kIsWeb,
          verification: false,
        );
        _showNotice(
          message,
          kIsWeb ? MessageKind.warning : MessageKind.info,
        );
        AccessibilityService.announcePolite(message);
        return;
      case WriteOutcome.confirmed:
        break;
    }

    if (localScheduleFailed) {
      const message = MessagePolicy.notificationNotScheduled;
      _showNotice(message, MessageKind.warning);
      AccessibilityService.announcePolite(message);
      return;
    }

    AccessibilityService.announceSuccess(successMessage);
  }

  @override
  void initState() {
    super.initState();
    _currentNotifications = List.from(widget.dayNotifications);

    widget.notificationsProvider.addListener(_syncNotificationsFromProvider);
    _syncNotificationsFromProvider();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _heightAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    widget.notificationsProvider.removeListener(_syncNotificationsFromProvider);
    _animationController.dispose();
    super.dispose();
  }

  void _toggleNotifications() {
    _clearNotice();
    setState(() {
      _showNotifications = !_showNotifications;
    });

    if (_showNotifications) {
      _animationController.forward();
      AccessibilityService.announcePolite('Εμφάνιση υπενθυμίσεων');
    } else {
      _animationController.reverse();
      AccessibilityService.announcePolite('Απόκρυψη υπενθυμίσεων');
    }
  }

  Future<void> _addNotification() async {
    DebugConfig.print('🔔 [DIALOG] _addNotification called');
    _clearNotice();

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => NotificationEditDialog(selectedDate: widget.day),
    );

    DebugConfig.print('🔔 [DIALOG] Result: $result');

    if (result == null || !mounted) return;

    try {
      final scheduledFor = result['scheduledFor'] as DateTime;
      final message = result['message'] as String;

      final isRecurring = (result['isRecurring'] as bool?) ?? false;
      final frequency = result['frequency'] as String?; // daily|weekly|monthly
      final frequencyInterval = result['frequencyInterval'] as int?;
      final skipWeekends = (result['skipWeekends'] as bool?) ?? false;

      final recurringEndAt = result['recurringEndAt'] as DateTime?;
      final maxOccurrences = result['maxOccurrences'] as int?;

      final created = await widget.notificationsProvider.createNotification(
        title: 'Υπενθύμιση',
        message: message,
        scheduledFor: scheduledFor,
        isRecurring: isRecurring,
        frequency: frequency,
        frequencyInterval: frequencyInterval,
        skipWeekends: skipWeekends,
        recurringEndAt: recurringEndAt,
        maxOccurrences: maxOccurrences,
      );
      DebugConfig.print('🔔 [DIALOG] Created notification: ${created.uuid}');

      // ✅ UI refresh (χωρίς delays)
      final updatedNotifications = widget.notificationsProvider
          .getNotificationsForDate(widget.day);
      if (!mounted) return;

      setState(() {
        _currentNotifications = List.from(updatedNotifications);
      });

      _showOutcomeNotice(
        result: created.result,
        localScheduleFailed: created.localScheduleFailed,
        failureAction: 'δημιουργίας υπενθύμισης',
        successMessage: 'Η υπενθύμιση δημιουργήθηκε επιτυχώς',
      );
    } catch (e, stackTrace) {
      DebugConfig.print('❌ [DIALOG] ERROR: $e');
      DebugConfig.print('❌ [DIALOG] Stack: $stackTrace');
      final message = MessagePolicy.fromError(
        e,
        action: 'δημιουργίας υπενθύμισης',
      );
      if (mounted) {
        _showNotice(message, MessageKind.error);
        AccessibilityService.announceError(message);
      }
    }
  }

  Future<void> _editNotification(NotificationModel notification) async {
    _clearNotice();
    // ✅ Block editing for recurring children (keep only root editable)
    final occIndex = notification.occurrenceIndex ?? 0;
    if (notification.isRecurring && occIndex > 0) {
      if (mounted) {
        const message =
            'Επαναλαμβανόμενο: δεν επιτρέπεται επεξεργασία σε εμφάνιση.';
        _showNotice(message, MessageKind.info);
        AccessibilityService.announcePolite(message);
      }
      return;
    }

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => NotificationEditDialog(
        selectedDate: widget.day,
        notification: notification,
      ),
    );

    if (result == null || !mounted) return;

    try {
      final newMessage = result['message'] as String;
      final newScheduledFor = result['scheduledFor'] as DateTime;

      final isRecurring = (result['isRecurring'] as bool?) ?? false;
      final frequency = result['frequency'] as String?;
      final frequencyInterval = result['frequencyInterval'] as int?;
      final skipWeekends = (result['skipWeekends'] as bool?) ?? false;

      final recurringEndAt = result['recurringEndAt'] as DateTime?;
      final maxOccurrences = result['maxOccurrences'] as int?;

      final updated = await widget.notificationsProvider.updateNotification(
        notificationId: notification.uuid,
        message: newMessage,
        scheduledFor: newScheduledFor,
        isRecurring: isRecurring,
        frequency: frequency,
        frequencyInterval: frequencyInterval,
        skipWeekends: skipWeekends,
        recurringEndAt: recurringEndAt,
        maxOccurrences: maxOccurrences,
      );

      // ✅ UI refresh
      final updatedNotifications = widget.notificationsProvider
          .getNotificationsForDate(widget.day);
      if (!mounted) return;

      setState(() {
        _currentNotifications = List.from(updatedNotifications);
      });

      _showOutcomeNotice(
        result: updated.result,
        localScheduleFailed: updated.localScheduleFailed,
        failureAction: 'ενημέρωσης υπενθύμισης',
        successMessage: 'Η υπενθύμιση ενημερώθηκε',
      );
    } catch (e) {
      DebugConfig.print('❌ Error updating: $e');
      final message = MessagePolicy.fromError(
        e,
        action: 'ενημέρωσης υπενθύμισης',
      );
      if (mounted) {
        _showNotice(message, MessageKind.error);
        AccessibilityService.announceError(message);
      }
    }
  }

  Future<void> _deleteNotification(NotificationModel notification) async {
    _clearNotice();
    // Αν είναι recurring, δίνουμε επιλογή: Μόνο αυτό / Όλη η σειρά
    if (notification.isRecurring) {
      final choice = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: ColorsUI.getSurface(context.brightness),
          title: Text(
            'Διαγραφή Επαναλαμβανόμενης Υπενθύμισης',
            style: TypographyUI.titleMedium(context.brightness),
          ),
          content: Text(
            'Θέλετε να διαγράψετε μόνο αυτή την εμφάνιση ή όλη τη σειρά;',
            style: TypographyUI.bodyMedium(context.brightness),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, 'cancel'),
              child: Text(
                'Ακύρωση',
                style: TypographyUI.labelLarge(context.brightness),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, 'one'),
              child: Text(
                'Μόνο αυτό',
                style: TypographyUI.labelLarge(
                  context.brightness,
                ).copyWith(color: ColorsUI.getError(context.brightness)),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, 'series'),
              child: Text(
                'Όλη η σειρά',
                style: TypographyUI.labelLarge(context.brightness).copyWith(
                  color: ColorsUI.getError(context.brightness),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      );

      if (choice == null || choice == 'cancel' || !mounted) return;

      try {
        WriteOutcomeResult? outcomeResult;
        var localFailed = false;
        if (choice == 'one') {
          // ✅ Skip ONLY this occurrence, but keep series alive (offline-safe)
          final res = await widget.notificationsProvider
              .skipRecurringOccurrence(notification.uuid);
          outcomeResult = res.result;
          localFailed = res.localScheduleFailed;
        } else if (choice == 'series') {
          final sid = (notification.seriesId ?? notification.uuid).trim();
          final res = await widget.notificationsProvider
              .deleteRecurringSeries(sid);
          outcomeResult = res.result;
          localFailed = res.localScheduleFailed;
        }

        // ✅ UI refresh
        final updatedNotifications = widget.notificationsProvider
            .getNotificationsForDate(widget.day);
        if (!mounted) return;

        setState(() {
          _currentNotifications = List.from(updatedNotifications);
        });

        if (outcomeResult != null) {
          _showOutcomeNotice(
            result: outcomeResult,
            localScheduleFailed: localFailed,
            failureAction: 'διαγραφής υπενθύμισης',
            successMessage: 'Η διαγραφή ολοκληρώθηκε',
          );
        }
      } catch (e) {
        DebugConfig.print('❌ Error deleting recurring: $e');
        final message = MessagePolicy.fromError(
          e,
          action: 'διαγραφής υπενθύμισης',
        );
        if (mounted) {
          _showNotice(message, MessageKind.error);
          AccessibilityService.announceError(message);
        }
      }

      return;
    }

    // Μη-recurring: κρατάμε την παλιά συμπεριφορά (confirm)
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: ColorsUI.getSurface(context.brightness),
        title: Text(
          'Διαγραφή Υπενθύμισης',
          style: TypographyUI.titleMedium(context.brightness),
        ),
        content: Text(
          'Είστε σίγουροι ότι θέλετε να διαγράψετε αυτή την υπενθύμιση;',
          style: TypographyUI.bodyMedium(context.brightness),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Ακύρωση',
              style: TypographyUI.labelLarge(context.brightness),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              'Διαγραφή',
              style: TypographyUI.labelLarge(
                context.brightness,
              ).copyWith(color: ColorsUI.getError(context.brightness)),
            ),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    try {
      final deleted = await widget.notificationsProvider.deleteNotification(
        notification.uuid,
      );

      // ✅ UI refresh
      final updatedNotifications = widget.notificationsProvider
          .getNotificationsForDate(widget.day);
      if (!mounted) return;

      setState(() {
        _currentNotifications = List.from(updatedNotifications);
      });

      _showOutcomeNotice(
        result: deleted.result,
        localScheduleFailed: deleted.localScheduleFailed,
        failureAction: 'διαγραφής υπενθύμισης',
        successMessage: 'Η υπενθύμιση διαγράφηκε',
      );
    } catch (e) {
      DebugConfig.print('❌ Error deleting: $e');
      final message = MessagePolicy.fromError(
        e,
        action: 'διαγραφής υπενθύμισης',
      );
      if (mounted) {
        _showNotice(message, MessageKind.error);
        AccessibilityService.announceError(message);
      }
    }
  }

  void _syncNotificationsFromProvider() {
    if (!mounted) return;

    final updated = widget.notificationsProvider.getNotificationsForDate(
      widget.day,
    );

    // E171: σύγκριση ανά uuid/ουσιαστικό περιεχόμενο (χωρίς audit timestamps),
    // ώστε αλλαγές σε ίδιο πλήθος/IDs να μην χάνονται και να μην γίνονται
    // περιττά rebuilds από pending serverTimestamp.
    if (_currentNotifications.length == updated.length) {
      var sameContent = true;
      for (var i = 0; i < updated.length; i++) {
        if (!_currentNotifications[i].hasSameContent(updated[i])) {
          sameContent = false;
          break;
        }
      }
      if (sameContent) return;
    }

    setState(() {
      _currentNotifications = List.from(updated);
    });
  }

  void _showTransactionList({required String type}) {
    final transactions = type == 'income'
        ? widget.incomeTransactions
        : widget.expenseTransactions;

    if (transactions.isEmpty) return;

    final label = type == 'income' ? 'Έσοδα' : 'Έξοδα';

    DebugConfig.print(
      '📅 [BOTTOM_SHEET] Showing $label transactions: ${transactions.length} items',
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: ColorsUI.getSurface(Theme.of(context).brightness),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => _TransactionListSheet(
        type: type,
        transactions: transactions,
        categoriesProvider: widget.categoriesProvider,
        accountsProvider: widget.accountsProvider,
      ),
    );
  }

  String _formatSelectedDate(DateTime date) {
    const weekdays = [
      'Δευτέρα',
      'Τρίτη',
      'Τετάρτη',
      'Πέμπτη',
      'Παρασκευή',
      'Σάββατο',
      'Κυριακή',
    ];
    final weekday = weekdays[date.weekday - 1];

    const monthNames = [
      'Ιανουαρίου',
      'Φεβρουαρίου',
      'Μαρτίου',
      'Απριλίου',
      'Μαΐου',
      'Ιουνίου',
      'Ιουλίου',
      'Αυγούστου',
      'Σεπτεμβρίου',
      'Οκτωβρίου',
      'Νοεμβρίου',
      'Δεκεμβρίου',
    ];

    return '$weekday ${date.day.toString().padLeft(2, '0')} ${monthNames[date.month - 1]}';
  }

  Widget _buildNotice(
    BuildContext context,
    String message,
    MessageKind kind,
  ) {
    final brightness = context.brightness;
    final background = MessagePolicy.backgroundFor(kind, brightness);
    final foreground = ColorsUI.getAccessibleTextColor(background);
    return Container(
      key: _noticeKey,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(MessagePolicy.iconFor(kind), color: foreground, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TypographyUI.bodySmall(
                brightness,
              ).copyWith(color: foreground),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    DebugConfig.print(
      '🔔 [DIALOG] Building with ${_currentNotifications.length} notifications',
    );

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      backgroundColor: Colors.transparent,
      child: Semantics(
        scopesRoute: true,
        namesRoute: true,
        explicitChildNodes: true,
        label: 'Λεπτομέρειες ημέρας ${_formatSelectedDate(widget.day)}',
        child: Container(
          constraints: const BoxConstraints(maxWidth: 500),
          decoration: BoxDecoration(
            color: ColorsUI.getSurface(context.brightness),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: ColorsUI.shadowLight.withValues(alpha: 0.25),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 🗓️ Title
                Text(
                  _formatSelectedDate(widget.day),
                  style: TypographyUI.titleLarge(
                    context.brightness,
                  ).copyWith(fontWeight: FontWeight.w600),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 20),

                // 💰 Totals
                Row(
                  children: [
                    Expanded(
                      child: _buildSummaryItem(
                        context: context,
                        label: 'Έσοδα',
                        amount: widget.dayData.income,
                        color: ColorsUI.getIncomeColor(context.brightness),
                        icon: Icons.add_circle,
                        onTap: widget.dayData.income > 0
                            ? () => _showTransactionList(type: 'income')
                            : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildSummaryItem(
                        context: context,
                        label: 'Έξοδα',
                        amount: widget.dayData.expense,
                        color: ColorsUI.getExpenseColor(context.brightness),
                        icon: Icons.remove_circle,
                        onTap: widget.dayData.expense > 0
                            ? () => _showTransactionList(type: 'expense')
                            : null,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // ✅ Notifications toggle button
                AccessibilityService.accessibleButton(
                  label: _showNotifications
                      ? 'Απόκρυψη υπενθυμίσεων'
                      : widget.isPastDay
                      ? 'Προβολή υπενθυμίσεων'
                      : 'Εμφάνιση υπενθυμίσεων',
                  hint: widget.isPastDay
                      ? 'Μόνο προβολή και διαγραφή υπενθυμίσεων'
                      : 'Πατήστε για διαχείριση υπενθυμίσεων',
                  onPressed: _toggleNotifications,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 16,
                    ),
                    decoration: BoxDecoration(
                      color: _showNotifications
                          ? ColorsUI.getPrimary(
                              context.brightness,
                            ).withValues(alpha: 0.1)
                          : ColorsUI.getSurface(context.brightness),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: widget.isPastDay
                            ? ColorsUI.getTextSecondary(
                                context.brightness,
                              ).withValues(alpha: 0.3)
                            : ColorsUI.getPrimary(
                                context.brightness,
                              ).withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        ExcludeSemantics(
                          child: Icon(
                            _showNotifications
                                ? Icons.notifications_active
                                : Icons.notifications_outlined,
                            color: widget.isPastDay
                                ? ColorsUI.getTextSecondary(context.brightness)
                                : ColorsUI.getPrimary(context.brightness),
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            widget.isPastDay
                                ? 'Υπενθυμίσεις (μόνο προβολή)'
                                : 'Υπενθυμίσεις',
                            style: TypographyUI.titleSmall(context.brightness)
                                .copyWith(
                                  color: widget.isPastDay
                                      ? ColorsUI.getTextSecondary(
                                          context.brightness,
                                        )
                                      : ColorsUI.getPrimary(context.brightness),
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ),
                        if (_currentNotifications.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: widget.isPastDay
                                  ? ColorsUI.getTextSecondary(
                                      context.brightness,
                                    )
                                  : ColorsUI.getPrimary(context.brightness),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '${_currentNotifications.length}',
                              style: TypographyUI.labelSmall(context.brightness)
                                  .copyWith(
                                    color: widget.isPastDay
                                        ? ColorsUI.getOnSecondary(
                                            context.brightness,
                                          )
                                        : ColorsUI.getOnPrimary(
                                            context.brightness,
                                          ),
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          ),
                        const SizedBox(width: 8),
                        ExcludeSemantics(
                          child: Icon(
                            _showNotifications
                                ? Icons.expand_less
                                : Icons.expand_more,
                            color: widget.isPastDay
                                ? ColorsUI.getTextSecondary(context.brightness)
                                : ColorsUI.getPrimary(context.brightness),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // E172: μόνιμη ενημέρωση σε Web/Windows (χωρίς τοπικές
                // ειδοποιήσεις), εκτός από το προσωρινό _notice.
                if (kIsWeb ||
                    defaultTargetPlatform == TargetPlatform.windows) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      ExcludeSemantics(
                        child: Icon(
                          Icons.notifications_off_outlined,
                          size: 16,
                          color: ColorsUI.getTextSecondary(context.brightness),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Σε αυτή τη συσκευή δεν εμφανίζονται ειδοποιήσεις.',
                          style: TypographyUI.bodySmall(
                            context.brightness,
                          ).copyWith(
                            color: ColorsUI.getTextSecondary(
                              context.brightness,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],

                // ✅ Animated notifications list
                SizeTransition(
                  sizeFactor: _heightAnimation,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: NotificationsListWidget(
                      notifications: _currentNotifications,
                      onAddNew: widget.isPastDay
                          ? () {
                              const message =
                                  'Δεν μπορείτε να προσθέσετε υπενθυμίσεις σε παρελθοντική ημέρα';
                              _showNotice(message, MessageKind.warning);
                              AccessibilityService.announcePolite(message);
                            }
                          : _addNotification,
                      onEdit: widget.isPastDay
                          ? (notification) {
                              const message =
                                  'Δεν μπορείτε να επεξεργαστείτε υπενθυμίσεις παρελθοντικής ημέρας';
                              _showNotice(message, MessageKind.warning);
                              AccessibilityService.announcePolite(message);
                            }
                          : _editNotification,
                      onDelete: _deleteNotification,
                    ),
                  ),
                ),

                if (_notice != null) ...[
                  const SizedBox(height: 12),
                  _buildNotice(context, _notice!, _noticeKind),
                ],

                const SizedBox(height: 24),

                // ✅ Close button
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      'Κλείσιμο',
                      style: TypographyUI.labelLarge(context.brightness),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryItem({
    required BuildContext context,
    required String label,
    required double amount,
    required Color color,
    required IconData icon,
    VoidCallback? onTap,
  }) {
    final formattedAmount = CurrencyFormatter.format(amount);

    return Semantics(
      label:
          '$label: $formattedAmount${onTap != null ? ". Πατήστε για λεπτομέρειες" : ""}',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: color.withValues(alpha: 0.3), width: 1),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ExcludeSemantics(child: Icon(icon, color: color, size: 20)),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: TypographyUI.labelLarge(
                      context.brightness,
                    ).copyWith(color: color),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                formattedAmount,
                style: TypographyUI.currencySmall(
                  context.brightness,
                ).copyWith(color: color, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// TRANSACTION LIST SHEET (calendar day detail)
// ============================================================

class _TransactionListSheet extends StatelessWidget {
  final String type; // 'income' | 'expense'
  final List<TransactionModel> transactions;
  final CategoriesProvider categoriesProvider;
  final AccountsProvider accountsProvider;

  const _TransactionListSheet({
    required this.type,
    required this.transactions,
    required this.categoriesProvider,
    required this.accountsProvider,
  });

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final label = type == 'income' ? 'Έσοδα' : 'Έξοδα';
    final color = type == 'income'
        ? ColorsUI.getIncomeColor(brightness)
        : ColorsUI.getExpenseColor(brightness);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.only(
          left: 16,
          right: 16,
          top: 12,
          bottom: 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            ExcludeSemantics(
              child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: ColorsUI.getDivider(brightness),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Title
            Row(
              children: [
                Icon(
                  type == 'income' ? Icons.add_circle : Icons.remove_circle,
                  color: color,
                  size: 24,
                ),
                const SizedBox(width: 8),
                Text(
                  '$label — ${transactions.length} κινήσεις',
                  style: TypographyUI.titleMedium(
                    brightness,
                  ).copyWith(fontWeight: FontWeight.w600),
                ),
                const Spacer(),
                AccessibilityService.semanticIconButton(
                  label: 'Κλείσιμο',
                  button: IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: ExcludeSemantics(
                      child: Icon(
                        Icons.close,
                        color: ColorsUI.getTextSecondary(brightness),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Transaction list
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.5,
              ),
              child: ListView.separated(
                shrinkWrap: true,
                physics: const BouncingScrollPhysics(),
                itemCount: transactions.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final tx = transactions[index];
                  final absAmount = tx.amount.abs();
                  final formattedAmount = CurrencyFormatter.format(absAmount);

                  // Category name
                  String categoryName = 'Χωρίς κατηγορία';
                  if (tx.categoryId != null) {
                    final cat = categoriesProvider.getCategoryByUuid(
                      tx.categoryId!,
                    );
                    if (cat != null) {
                      categoryName = cat.name;
                      if (tx.subcategoryId != null) {
                        final sub = categoriesProvider.getSubcategoryByUuid(
                          tx.categoryId!,
                          tx.subcategoryId!,
                        );
                        if (sub != null) {
                          categoryName = '${cat.name} / ${sub.name}';
                        }
                      }
                    }
                  }

                  // Account name
                  String accountName = 'Άγνωστος λογαριασμός';
                  final acc = accountsProvider.getAccountByUuid(tx.accountId);
                  if (acc != null) {
                    accountName = acc.name;
                  }

                  DebugConfig.print(
                    '📅 [BOTTOM_SHEET] tx: $categoryName $formattedAmount ($accountName)',
                  );

                  return Semantics(
                    label:
                        '$categoryName: $formattedAmount, $accountName${tx.notes != null && tx.notes!.isNotEmpty ? ". ${tx.notes}" : ""}',
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: ColorsUI.getCard(brightness),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: ColorsUI.getBorder(brightness),
                        ),
                      ),
                      child: Row(
                        children: [
                          // Category icon
                          ExcludeSemantics(
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                type == 'income'
                                    ? Icons.add_circle_outline
                                    : Icons.remove_circle_outline,
                                color: color,
                                size: 20,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),

                          // Text
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  categoryName,
                                  style: TypographyUI.bodyLarge(
                                    brightness,
                                  ).copyWith(fontWeight: FontWeight.w600),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (tx.notes != null && tx.notes!.isNotEmpty)
                                  Text(
                                    tx.notes!,
                                    style: TypographyUI.bodySmall(brightness)
                                        .copyWith(
                                          color: ColorsUI.getTextSecondary(
                                            brightness,
                                          ),
                                        ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                Text(
                                  accountName,
                                  style: TypographyUI.bodySmall(brightness)
                                      .copyWith(
                                        color: ColorsUI.getTextSecondary(
                                          brightness,
                                        ),
                                        fontSize: 11,
                                      ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(width: 8),

                          // Amount
                          Text(
                            '${type == 'income' ? '+' : '-'}$formattedAmount',
                            style: TypographyUI.currencySmall(brightness)
                                .copyWith(
                                  color: color,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
