// ============================================================
// FILE: stats4_budget_page.dart
// Path: lib/presentation/screens/stats/stats4_budget_page.dart
// Ρόλος: Πρόβλεψη Στόχου Εξοικονόμησης ανά κατηγορία/υποκατηγορία
// ✅ UTF-8 | Providers | Offline-safe | Accessibility | Dark mode
// ✅ Export Excel + PDF | Responsive | SessionScope
// ✅ v2: Αποθήκευση ως Προϋπολογισμός στη βάση
// ============================================================

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:excel/excel.dart' hide Border;
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:provider/provider.dart';

import 'package:family_economy/core/accessibility/accessibility_service.dart';
import 'package:family_economy/core/messaging/app_messenger.dart';
import 'package:family_economy/core/services/connectivity_service.dart';
import 'package:family_economy/core/session/session_scope.dart';
import 'package:family_economy/core/theme/ui_tokens.dart';
import 'package:family_economy/core/utils/amount_parser.dart';
import 'package:family_economy/core/utils/calendar_date_policy.dart';
import 'package:family_economy/core/utils/currency_formatter.dart';
import 'package:family_economy/core/utils/message_policy.dart';
import 'package:family_economy/core/utils/movement_sum_policy.dart';
import 'package:family_economy/core/utils/number_display.dart';
import 'package:family_economy/core/utils/period_lease_policy.dart';
import 'package:family_economy/core/utils/report_selection.dart';
import 'package:family_economy/core/utils/stats4_policy.dart';
import 'package:family_economy/core/utils/subcategory_policy.dart';
import 'package:family_economy/core/utils/write_outcome.dart';
import 'package:family_economy/models/budget_model.dart';
import 'package:family_economy/providers/accounts_provider.dart';
import 'package:family_economy/providers/budgets_provider.dart';
import 'package:family_economy/providers/categories_provider.dart';
import 'package:family_economy/providers/transactions_provider.dart';

// ─────────────────────────────────────────────
// Μοντέλο αποτελέσματος ανά κατηγορία
// ─────────────────────────────────────────────
class _CategoryBudget {
  final String categoryId;
  final String categoryName;
  final double historicalAvgPerDay;
  final double suggestedBudget;
  final List<_SubcategoryBudget> subcategories;
  // ✅ ΝΕΟ: διαχωρισμός real από uncategorized
  final int realSubcategoryCount;
  final bool hasUncategorizedExpenses;

  const _CategoryBudget({
    required this.categoryId,
    required this.categoryName,
    required this.historicalAvgPerDay,
    required this.suggestedBudget,
    required this.subcategories,
    this.realSubcategoryCount = 0,
    this.hasUncategorizedExpenses = false,
  });
}

class _SubcategoryBudget {
  final String subcategoryId;
  final String subcategoryName;
  final double historicalAvgPerDay;
  final double suggestedBudget;

  const _SubcategoryBudget({
    required this.subcategoryId,
    required this.subcategoryName,
    required this.historicalAvgPerDay,
    required this.suggestedBudget,
  });
}

// ─────────────────────────────────────────────
// Τύποι επιλεγμένης περιόδου
// ─────────────────────────────────────────────
enum _PeriodType { week, month, year, custom }

// ─────────────────────────────────────────────
// Είσοδοι υπολογισμού όπως καταγράφηκαν στο πάτημα «Υπολόγισε Στόχο»
// ─────────────────────────────────────────────
class _CalcInput {
  final Stats4AverageWindowType windowType;
  final DateTime? windowStart;
  final DateTime? windowEnd;
  final double goal;
  final int periodDays;
  final String periodLabel;
  final String signature;
  final ReportSelection selection;
  final List<String> exclusionLabels;

  const _CalcInput({
    required this.windowType,
    required this.windowStart,
    required this.windowEnd,
    required this.goal,
    required this.periodDays,
    required this.periodLabel,
    required this.signature,
    required this.selection,
    required this.exclusionLabels,
  });
}

// ─────────────────────────────────────────────
// Αποτέλεσμα υπολογισμού από τα δεδομένα του provider
// ─────────────────────────────────────────────
class _CalcOutcome {
  final List<_CategoryBudget>? results;
  final Stats4Window? window;
  final Stats4BudgetScope? scope;
  final String? errorMsg;

  const _CalcOutcome.ok(this.results, this.window, this.scope)
      : errorMsg = null;
  const _CalcOutcome.failed(this.errorMsg)
      : results = null,
        window = null,
        scope = null;
}

// ─────────────────────────────────────────────
// Σελίδα
// ─────────────────────────────────────────────
class Stats4BudgetPage extends StatefulWidget {
  const Stats4BudgetPage({super.key});

  @override
  State<Stats4BudgetPage> createState() => _Stats4BudgetPageState();
}

class _Stats4BudgetPageState extends State<Stats4BudgetPage> {

  // ── STATE ────────────────────────────────
  _PeriodType _selectedPeriodType = _PeriodType.month;
  DateTime? _customStart;
  DateTime? _customEnd;
  double _savingsGoalPct = 10.0;

  // Περίοδος υπολογισμού Μ.Ο. — ανεξάρτητη από την Περίοδο Στόχου
  Stats4AverageWindowType _avgWindowType = Stats4AverageWindowType.allHistory;
  DateTime? _avgStart;
  DateTime? _avgEnd;

  bool _isLoading = false;
  bool _hasCalculated = false;
  String? _errorMsg;

  List<_CategoryBudget> _results = [];
  String _periodLabel = '';
  int _periodDays = 30;

  // Για export
  List<_CategoryBudget> _lastResults = [];
  String _lastPeriodLabel = '';
  double _lastGoalPct = 0;
  List<String> _lastExclusionLabels = const <String>[];

  // E149: scope αποθήκευσης από τον ίδιο υπολογισμό/καταλόγους με τα αποτελέσματα.
  Stats4BudgetScope? _lastScope;

  // E148: επιλογή λογαριασμών/κατηγοριών/υποκατηγοριών (προσωρινή ανά ζωή σελίδας)
  final ReportSelection _selection = ReportSelection();
  String? get _exclusionsLabel =>
      Stats4Policy.exclusionsLabel(_lastExclusionLabels);

  // Για αποθήκευση budget
  bool _budgetSaved = false;
  bool _isSavingBudget = false;

  late final TextEditingController _goalController;
  int _totalHistoricalDays = 0;
  String _windowLabel = '';

  // Real-time δεδομένα (TransactionsProvider με lease E118)
  static const String _periodKey = 'STATS4_PAGE';
  TransactionsProvider? _transP;
  CategoriesProvider? _catP;
  AccountsProvider? _accP;
  PeriodLease? _periodLease;
  (DateTime, DateTime)? _loadedRange;
  _CalcInput? _calcInput;
  bool _awaitingData = false;

  final Map<String, bool> _expandedCategories = {};

  @override
  void initState() {
    super.initState();
    _goalController = TextEditingController(text: '10');
    AccessibilityService.announceAfterFirstFrame(
      context,
      'Στόχος Εξοικονόμησης. '
          'Ορίστε χρονική περίοδο και ποσοστό μείωσης εξόδων.',
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final transP = context.read<TransactionsProvider>();
    if (!identical(transP, _transP)) {
      _transP?.removeListener(_onDataChanged);
      _transP = transP;
      transP.addListener(_onDataChanged);
    }
    final catP = context.read<CategoriesProvider>();
    if (!identical(catP, _catP)) {
      _catP?.removeListener(_onDataChanged);
      _catP = catP;
      catP.addListener(_onDataChanged);
    }
    final accP = context.read<AccountsProvider>();
    if (!identical(accP, _accP)) {
      _accP?.removeListener(_onDataChanged);
      _accP = accP;
      accP.addListener(_onDataChanged);
    }
  }

  @override
  void dispose() {
    _transP?.removeListener(_onDataChanged);
    _catP?.removeListener(_onDataChanged);
    _accP?.removeListener(_onDataChanged);
    _periodLease?.release();
    _goalController.dispose();
    super.dispose();
  }

  // ── Helpers ────────────────────────────────

  /// E148: συγχρονισμός επιλογής με τους ορατούς καταλόγους των providers.
  /// Νέοι λογαριασμοί/κατηγορίες ξεκινούν επιλεγμένοι· νέα υποκατηγορία
  /// ακολουθεί την κατάσταση της κατηγορίας της.
  void _syncSelection(AccountsProvider accP, CategoriesProvider catP) {
    final accounts = <AccountModel>[
      ...accP.accounts,
      ...accP.archivedAccounts,
    ];
    _selection.syncAccounts(accounts.map((a) => a.uuid));
    final expenseCategories = catP.getCategoriesByType('expense');
    _selection.syncCategories(expenseCategories.map((c) => c.uuid));
    for (final cat in expenseCategories) {
      final subs = catP.getSubcategoriesForCategory(cat.uuid);
      _selection.syncSubcategories(
        cat.uuid,
        subs.map((s) => s.uuid),
        newDefault: NewSubcategoryDefault.followCategory,
      );
    }
  }

  void _onAccountSelectionChanged(String accountId, bool selected) {
    setState(() {
      _selection.setAccountSelection(accountId, selected);
      _hasCalculated = false;
      _budgetSaved = false;
      _errorMsg = null;
    });
  }

  void _onCategorySelectionChanged(
    String categoryId,
    bool selected,
    Iterable<String> activeSubcategoryIds,
  ) {
    setState(() {
      _selection.setCategorySelection(
        categoryId,
        selected,
        activeSubcategoryIds,
      );
      if (selected) _expandedCategories[categoryId] = true;
      _hasCalculated = false;
      _budgetSaved = false;
      _errorMsg = null;
    });
  }

  void _onSubcategorySelectionChanged(
    String categoryId,
    String subcategoryId,
    bool selected,
  ) {
    setState(() {
      _selection.setSubcategorySelection(
        categoryId,
        subcategoryId,
        selected,
      );
      _hasCalculated = false;
      _budgetSaved = false;
      _errorMsg = null;
    });
  }

  void _toggleCategoryExpansion(String categoryId) {
    setState(() {
      _expandedCategories[categoryId] =
          !(_expandedCategories[categoryId] ?? false);
    });
    AccessibilityService.announcePolite(
      (_expandedCategories[categoryId] ?? false)
          ? 'Άνοιξε η κατηγορία'
          : 'Έκλεισε η κατηγορία',
    );
  }

  String _fmtAmt(double v) => CurrencyFormatter.format(v);

  String _buildPeriodLabel() {
    switch (_selectedPeriodType) {
      case _PeriodType.week:
        return 'Εβδομάδα (7 ημέρες)';
      case _PeriodType.month:
        return 'Μήνας (30 ημέρες)';
      case _PeriodType.year:
        return 'Έτος (365 ημέρες)';
      case _PeriodType.custom:
        if (_customStart == null || _customEnd == null) return 'Προσαρμοσμένο';
        final days = Stats4Policy.inclusiveDays(_customStart!, _customEnd!);
        final fmt = DateFormat('dd/MM/yyyy');
        return 'Προσαρμοσμένο: ${fmt.format(_customStart!)} - ${fmt.format(_customEnd!)} ($days ημέρες)';
    }
  }

  int _getPeriodDays() {
    switch (_selectedPeriodType) {
      case _PeriodType.week:   return 7;
      case _PeriodType.month:  return 30;
      case _PeriodType.year:   return 365;
      case _PeriodType.custom:
        if (_customStart == null || _customEnd == null) return 30;
        return Stats4Policy.inclusiveDays(_customStart!, _customEnd!);
    }
  }

  // Υπολογισμός ημερομηνιών για τον νέο προϋπολογισμό
  // Ξεκινά από σήμερα και καλύπτει την επιλεγμένη περίοδο.
  // Ημερολογιακή αριθμητική (E140): χωρίς add(Duration(days:...)) σε DST.
  (DateTime start, DateTime end) _getBudgetDateRange() {
    final today = CalendarDatePolicy.dateOnly(DateTime.now());

    switch (_selectedPeriodType) {
      case _PeriodType.week:
        return (today, CalendarDatePolicy.addDays(today, 6));
      case _PeriodType.month:
        return (today, CalendarDatePolicy.addDays(today, 29));
      case _PeriodType.year:
        return (today, CalendarDatePolicy.addDays(today, 364));
      case _PeriodType.custom:
        if (_customStart != null && _customEnd != null) {
          return (
            CalendarDatePolicy.dateOnly(_customStart!),
            CalendarDatePolicy.dateOnly(_customEnd!),
          );
        }
        return (today, CalendarDatePolicy.addDays(today, 29));
    }
  }

  String _getPeriodTypeString() {
    switch (_selectedPeriodType) {
      case _PeriodType.week:   return 'weekly';
      case _PeriodType.month:  return 'monthly';
      case _PeriodType.year:   return 'yearly';
      case _PeriodType.custom: return 'custom';
    }
  }

  // ── Main calculation ────────────────────────

  String _inputSignature() =>
      '${_avgWindowType.index}|$_avgStart|$_avgEnd|'
      '${_selectedPeriodType.index}|$_customStart|$_customEnd|'
      '${_goalController.text.trim()}|${_selection.signature()}';

  void _selectAvgWindow(Stats4AverageWindowType type) {
    setState(() {
      _avgWindowType = type;
      _hasCalculated = false;
      _budgetSaved = false;
    });
  }

  String _windowIssueMessage(Stats4WindowIssue? issue) {
    switch (issue) {
      case Stats4WindowIssue.customIncomplete:
        return 'Ορίστε ημερομηνία έναρξης και λήξης για την περίοδο '
            'υπολογισμού μέσων όρων.';
      case Stats4WindowIssue.customInvalid:
        return 'Η ημερομηνία έναρξης πρέπει να είναι πριν από τη λήξη.';
      case Stats4WindowIssue.noExpenses:
      case null:
        return 'Δεν βρέθηκαν έξοδα στην περίοδο υπολογισμού μέσων όρων. '
            'Δοκιμάστε άλλη περίοδο.';
    }
  }

  void _calculate() {
    // Offline: δεν μπλοκάρουμε — το Firestore χρησιμοποιεί local cache.

    final accP = _accP;
    final catP = _catP;
    if (accP == null || catP == null) return;

    // E148: loading guard πριν από τους ελέγχους εισόδου — όσο οι κατάλογοι
    // φορτώνουν δεν βγάζουμε ψευδές «δεν υπάρχει επιλογή».
    if (accP.isLoading || catP.isLoading) {
      setState(() => _errorMsg =
          'Τα δεδομένα λογαριασμών και κατηγοριών φορτώνουν ακόμη. '
          'Δοκιμάστε ξανά σε λίγο.');
      return;
    }

    _syncSelection(accP, catP);

    final goalResult = validateAmountInput(
      _goalController.text,
      AmountFieldPolicy.percentage,
    );
    if (goalResult is! AmountValid) {
      setState(() => _errorMsg = MessagePolicy.savingsGoalRange);
      return;
    }
    final goal = goalResult.value;

    if (_avgWindowType == Stats4AverageWindowType.custom) {
      if (_avgStart == null || _avgEnd == null) {
        setState(() => _errorMsg =
            _windowIssueMessage(Stats4WindowIssue.customIncomplete));
        return;
      }
      if (_avgStart!.isAfter(_avgEnd!)) {
        setState(() =>
            _errorMsg = _windowIssueMessage(Stats4WindowIssue.customInvalid));
        return;
      }
    }

    if (_selectedPeriodType == _PeriodType.custom &&
        (_customStart == null || _customEnd == null)) {
      setState(() {
        _errorMsg = 'Ορίστε ημερομηνία έναρξης και λήξης για την προσαρμοσμένη περίοδο.';
      });
      return;
    }

    // E148: τουλάχιστον ένας λογαριασμός και μία κατηγορία/υποκατηγορία.
    final accounts = <AccountModel>[
      ...accP.accounts,
      ...accP.archivedAccounts,
    ];
    if (!_selection.hasAnyAccountSelection(
      visibleAccountIds: accounts.map((a) => a.uuid),
    )) {
      setState(() => _errorMsg = 'Επιλέξτε τουλάχιστον έναν λογαριασμό.');
      return;
    }
    final expenseCategories = catP.getCategoriesByType('expense');
    final activeSubsByCategory = <String, List<String>>{
      for (final cat in expenseCategories)
        cat.uuid: catP
            .getSubcategoriesForCategory(cat.uuid)
            .map((s) => s.uuid)
            .toList(),
    };
    if (!_selection.hasAnyCategorySelection(
      visibleCategoryIds: expenseCategories.map((c) => c.uuid),
      activeSubcategoryIdsByCategory: activeSubsByCategory,
    )) {
      setState(() => _errorMsg =
          'Επιλέξτε τουλάχιστον μία κατηγορία ή υποκατηγορία.');
      return;
    }

    final range = Stats4Policy.loadRange(
      type: _avgWindowType,
      today: DateTime.now(),
      customStart: _avgStart,
      customEnd: _avgEnd,
    );

    // Snapshot επιλογής + σημειώσεων εξαιρέσεων: ό,τι δείχνουν αποτελέσματα,
    // διάλογος και exports αντιστοιχεί σε αυτόν τον υπολογισμό.
    final selectionSnapshot = _selection.copy();
    final exclusionItems = selectionSnapshot.exclusionLabels(
      accounts: accounts.map((a) => (id: a.uuid, name: a.name)),
      categories: expenseCategories.map((c) => (id: c.uuid, name: c.name)),
      subcategoriesByCategory: <String, List<ReportSelectionItem>>{
        for (final cat in expenseCategories)
          cat.uuid: catP
              .getSubcategoriesForCategory(cat.uuid)
              .map((s) => (id: s.uuid, name: s.name))
              .toList(),
      },
    );

    setState(() {
      _isLoading = true;
      _errorMsg = null;
      _hasCalculated = false;
      _budgetSaved = false;
      _awaitingData = true;
      _calcInput = _CalcInput(
        windowType: _avgWindowType,
        windowStart: _avgStart,
        windowEnd: _avgEnd,
        goal: goal,
        periodDays: _getPeriodDays(),
        periodLabel: _buildPeriodLabel(),
        signature: _inputSignature(),
        selection: selectionSnapshot,
        exclusionLabels: List.unmodifiable(exclusionItems),
      );
    });

    AccessibilityService.announcePolite('Υπολογισμός προβλέψεων...');

    _ensureListener(range.$1, range.$2);
    _recompute();
  }

  /// E118: ένα lease για όλη τη ζωή της σελίδας· αλλαγή εύρους ξαναστήνει
  /// τον listener (idempotent για ίδιο εύρος).
  void _ensureListener(DateTime start, DateTime end) {
    final transP = _transP;
    if (transP == null) return;
    _loadedRange = (start, end);
    if (_periodLease != null) {
      unawaited(transP.loadPeriod(_periodKey, start, end));
    } else {
      _periodLease = transP.retainPeriod(_periodKey, start, end);
    }
  }

  void _onDataChanged() {
    if (!mounted) return;
    final accP = _accP;
    final catP = _catP;
    if (accP != null && catP != null) {
      _syncSelection(accP, catP);
    }
    if (!_awaitingData && !_hasCalculated) return;
    _recompute();
  }

  /// Υπολογίζει από την cache του provider όταν το dataset είναι έτοιμο και
  /// ξαναϋπολογίζει live όσο τα αποτελέσματα είναι ορατά.
  void _recompute() {
    final transP = _transP;
    final catP = _catP;
    final accP = _accP;
    final input = _calcInput;
    final range = _loadedRange;
    if (transP == null ||
        catP == null ||
        accP == null ||
        input == null ||
        range == null) {
      return;
    }
    if (!_awaitingData && !_hasCalculated) return;

    // Οι παράμετροι/επιλογές άλλαξαν στη διάρκεια της φόρτωσης ή όσο
    // φαίνονται αποτελέσματα: όχι παλιό αποτέλεσμα με νέα επιλογή.
    if (input.signature != _inputSignature()) {
      setState(() {
        _awaitingData = false;
        _isLoading = false;
        _hasCalculated = false;
      });
      return;
    }

    final loadError = transP.getErrorForPeriod(_periodKey);
    if (loadError != null) {
      setState(() {
        _awaitingData = false;
        _isLoading = false;
        _hasCalculated = false;
        _errorMsg = loadError;
      });
      return;
    }

    if (catP.isLoading || accP.isLoading) return;
    if (!transP.isPeriodReady(_periodKey, range.$1, range.$2)) return;

    final wasAwaiting = _awaitingData;
    final outcome = _computeOutcome(
      transP: transP,
      categoriesProvider: catP,
      accountsProvider: accP,
      input: input,
    );
    final results = outcome.results;
    final window = outcome.window;

    setState(() {
      _awaitingData = false;
      _isLoading = false;
      if (results == null || window == null) {
        _hasCalculated = false;
        _errorMsg = outcome.errorMsg;
        _lastExclusionLabels = const <String>[];
        _lastScope = null;
      } else {
        final fmt = DateFormat('dd/MM/yyyy');
        _hasCalculated = true;
        _errorMsg = null;
        _results = results;
        _lastResults = List.of(results);
        _periodLabel = input.periodLabel;
        _periodDays = input.periodDays;
        _lastPeriodLabel = input.periodLabel;
        _lastGoalPct = input.goal;
        _lastExclusionLabels = List.unmodifiable(input.exclusionLabels);
        _lastScope = outcome.scope;
        _savingsGoalPct = input.goal;
        _totalHistoricalDays = window.days;
        _windowLabel = '${fmt.format(window.start)} - ${fmt.format(window.end)}';
      }
    });

    if (wasAwaiting) {
      if (results != null) {
        AccessibilityService.announcePolite(
            'Ο υπολογισμός ολοκληρώθηκε. Βλέπετε ${results.length} κατηγορίες.');
      } else {
        AccessibilityService.announceAssertive('Σφάλμα κατά τον υπολογισμό.');
      }
    }
  }

  /// Καθαρός υπολογισμός από τις κινήσεις του provider (χωρίς I/O).
  _CalcOutcome _computeOutcome({
    required TransactionsProvider transP,
    required CategoriesProvider categoriesProvider,
    required AccountsProvider accountsProvider,
    required _CalcInput input,
  }) {
    final today = Stats4Policy.dateOnly(DateTime.now());
    final expenseCategories = categoriesProvider.getCategoriesByType('expense');
    final expenseCategoryIds = expenseCategories.map((c) => c.uuid).toSet();

    // E148: φίλτρα από το snapshot επιλογής του `_CalcInput` (όχι live maps).
    final accounts = <AccountModel>[
      ...accountsProvider.accounts,
      ...accountsProvider.archivedAccounts,
    ];
    final activeSubsByCategory = <String, List<String>>{
      for (final cat in expenseCategories)
        cat.uuid: categoriesProvider
            .getSubcategoriesForCategory(cat.uuid)
            .map((s) => s.uuid)
            .toList(),
    };
    final selectionFilters = input.selection.filterSets(
      visibleAccountIds: accounts.map((a) => a.uuid),
      visibleCategoryIds: expenseCategories.map((c) => c.uuid),
      activeSubcategoryIdsByCategory: activeSubsByCategory,
    );
    // E149: scope από το ίδιο snapshot επιλογής + ίδιους καταλόγους.
    final budgetScope = Stats4Policy.budgetScope(
      selection: input.selection,
      visibleAccountIds: accounts.map((a) => a.uuid),
      visibleCategoryIds: expenseCategories.map((c) => c.uuid),
      activeSubcategoryIdsByCategory: activeSubsByCategory,
    );

    // E110: το getTransactionsForPeriod εξαιρεί ήδη τις εκκρεμείς προγραμματισμένες.
    final txs = transP.getTransactionsForPeriod(_periodKey);

    // SPoT: έξοδα (doc kind) σε ενεργές κατηγορίες εξόδων, έως σήμερα.
    final eligible = MovementSumPolicy.filter(
      txs,
      MovementSumPolicy.optionsFor(
        MovementSurface.stats4,
        now: today,
        catalog: expenseCategoryIds,
        accountIds: selectionFilters.accountIds,
        categoryIds: selectionFilters.categoryIds,
        subcategoryIds: selectionFilters.subcategoryIds,
        withoutSubcategoryCategoryIds:
            selectionFilters.withoutSubcategoryCategoryIds,
        orphanSubcategoryCategoryIds:
            selectionFilters.orphanSubcategoryCategoryIds,
      ),
    ).where((t) => t.amount.abs() > 0).toList();

    DateTime? firstExpense;
    for (final t in eligible) {
      final d = Stats4Policy.dateOnly(t.date);
      if (firstExpense == null || d.isBefore(firstExpense)) firstExpense = d;
    }

    final resolved = Stats4Policy.resolveWindow(
      type: input.windowType,
      today: today,
      firstExpenseDate: firstExpense,
      customStart: input.windowStart,
      customEnd: input.windowEnd,
    );
    final window = resolved.window;
    if (window == null) {
      return _CalcOutcome.failed(_windowIssueMessage(resolved.issue));
    }

    // SPoT: παράθυρο υπολογισμού, ένα άθροισμα ανά κατηγορία/υποκατηγορία.
    final windowOptions = MovementSumPolicy.optionsFor(
      MovementSurface.stats4,
      now: today,
      from: window.start,
      to: DateTime(
        window.end.year,
        window.end.month,
        window.end.day,
        23,
        59,
        59,
        999,
      ),
      catalog: expenseCategoryIds,
      accountIds: selectionFilters.accountIds,
      categoryIds: selectionFilters.categoryIds,
      subcategoryIds: selectionFilters.subcategoryIds,
      withoutSubcategoryCategoryIds:
          selectionFilters.withoutSubcategoryCategoryIds,
      orphanSubcategoryCategoryIds:
          selectionFilters.orphanSubcategoryCategoryIds,
    );

    final windowTxs = MovementSumPolicy.filter(eligible, windowOptions);
    if (windowTxs.isEmpty) {
      return _CalcOutcome.failed(
          _windowIssueMessage(Stats4WindowIssue.noExpenses));
    }

    final catTotals = <String, double>{};
    final catSubTotals = <String, Map<String, double>>{};

    final byCategory = MovementSumPolicy.byCategory(
      windowTxs,
      windowOptions,
    );
    for (final entry in byCategory.entries) {
      catTotals[entry.key] = entry.value.gross;
    }

    for (final cat in expenseCategories) {
      final subIds = categoriesProvider
          .getSubcategoriesForCategory(cat.uuid)
          .map((s) => s.uuid)
          .toSet();
      final bySub = MovementSumPolicy.bySubcategory(
        windowTxs,
        windowOptions,
        categoryId: cat.uuid,
        knownSubcategoryIds: subIds,
      );
      catSubTotals[cat.uuid] = <String, double>{
        for (final entry in bySub.entries) entry.key: entry.value.gross,
      };
    }

    final results = <_CategoryBudget>[];
    for (final cat in expenseCategories) {
      final totalForCat = catTotals[cat.uuid] ?? 0.0;
      if (totalForCat == 0.0) continue;

      final dailyAvg = Stats4Policy.dailyAverage(totalForCat, window.days);
      final subMap = catSubTotals[cat.uuid] ?? const <String, double>{};
      final subcategoryResults = <_SubcategoryBudget>[];

      for (final sub in categoriesProvider.getSubcategoriesForCategory(cat.uuid)) {
        final subTotal = subMap[sub.uuid] ?? 0.0;
        if (subTotal == 0.0) continue;
        final subDailyAvg = Stats4Policy.dailyAverage(subTotal, window.days);
        subcategoryResults.add(_SubcategoryBudget(
          subcategoryId: sub.uuid,
          subcategoryName: sub.name,
          historicalAvgPerDay: subDailyAvg,
          suggestedBudget: Stats4Policy.suggested(
            dailyAvg: subDailyAvg,
            periodDays: input.periodDays,
            goalPct: input.goal,
          ),
        ));
      }

      final uncategorizedTotal =
          subMap[SubcategoryPolicy.withoutSubcategoryKey] ?? 0.0;
      if (uncategorizedTotal > 0.0) {
        final uDailyAvg =
            Stats4Policy.dailyAverage(uncategorizedTotal, window.days);
        subcategoryResults.add(_SubcategoryBudget(
          subcategoryId: SubcategoryPolicy.withoutSubcategoryKey,
          subcategoryName: '(Χωρίς υποκατηγορία)',
          historicalAvgPerDay: uDailyAvg,
          suggestedBudget: Stats4Policy.suggested(
            dailyAvg: uDailyAvg,
            periodDays: input.periodDays,
            goalPct: input.goal,
          ),
        ));
      }

      results.add(_CategoryBudget(
        categoryId: cat.uuid,
        categoryName: cat.name,
        historicalAvgPerDay: dailyAvg,
        suggestedBudget: Stats4Policy.suggested(
          dailyAvg: dailyAvg,
          periodDays: input.periodDays,
          goalPct: input.goal,
        ),
        subcategories: subcategoryResults,
        realSubcategoryCount: subcategoryResults
            .where((s) => s.subcategoryId != SubcategoryPolicy.withoutSubcategoryKey)
            .length,
        hasUncategorizedExpenses: uncategorizedTotal > 0.0,
      ));
    }

    results.sort((a, b) => b.suggestedBudget.compareTo(a.suggestedBudget));
    return _CalcOutcome.ok(results, window, budgetScope);
  }

  // ── Save as Budget ──────────────────────────

  Future<void> _showSaveBudgetDialog() async {
    final brightness = Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;
    final primary = ColorsUI.getPrimary(brightness);
    final textPrimary = ColorsUI.getTextPrimary(brightness);
    final textSecondary = ColorsUI.getTextSecondary(brightness);
    final cardColor = ColorsUI.getCard(brightness);

    final (startDate, endDate) = _getBudgetDateRange();
    final fmt = DateFormat('dd/MM/yyyy');

    // Snapshot: τα αποτελέσματα ανανεώνονται live· το dialog και η αποθήκευση
    // δουλεύουν πάντα πάνω στο ίδιο αντίγραφο.
    final results = List<_CategoryBudget>.of(_lastResults);
    final scope = _lastScope ?? const Stats4BudgetScope();
    final totalSuggested = results.fold(0.0, (s, r) => s + r.suggestedBudget);
    final exclusionsLabel = _exclusionsLabel;

    // Αν οι προϋπολογισμοί δεν έχουν φορτώσει, δεν ξέρουμε αν υπάρχει ήδη η ομάδα.
    final budgetsP = context.read<BudgetsProvider>();
    if (budgetsP.isLoading) {
      AppMessenger.info(
        context,
        'Οι προϋπολογισμοί φορτώνουν ακόμη. Δοκιμάστε ξανά σε λίγο.',
      );
      return;
    }
    final replaceCount = Stats4Policy.replaceableUuids(
      existing: budgetsP.budgets,
      start: startDate,
      end: endDate,
    ).length;

    // Count categories (exclude subcategories with __none__ from sub-budgets)
    final categoryCount = results.length;

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            ExcludeSemantics(
              child: Icon(Icons.savings_rounded, color: primary, size: 24),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Αποθήκευση Προϋπολογισμού',
                style: TextStyle(
                  color: textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Info description
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: primary.withValues(alpha: 0.25)),
                ),
                child: Text(
                  'Θέλετε να δημιουργηθεί αυτόματα ο παρακάτω προϋπολογισμός στη σελίδα Προϋπολογισμών; '
                  'Θα μετρά μόνο τις επιλεγμένες κινήσεις (λογαριασμοί/κατηγορίες/υποκατηγορίες).',
                  style: TextStyle(
                    color: textSecondary,
                    fontSize: 13,
                  ),
                ),
              ),
              if (replaceCount > 0) ...[
                const SizedBox(height: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: (isDark ? ColorsUI.warningDark : ColorsUI.warningLight)
                        .withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: (isDark ? ColorsUI.warningDark : ColorsUI.warningLight)
                          .withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ExcludeSemantics(
                        child: Icon(
                          Icons.warning_amber_rounded,
                          size: 15,
                          color:
                              isDark ? ColorsUI.warningDark : ColorsUI.warningLight,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Υπάρχει ήδη προϋπολογισμός «Εξοικονόμηση Περιόδου» '
                          'για την ίδια περίοδο ($replaceCount εγγραφές). '
                          'Θα αντικατασταθεί από τον νέο: παλιοί προϋπολογισμοί '
                          'κατηγοριών/υποκατηγοριών που δεν περιλαμβάνονται '
                          'τώρα (π.χ. εξαιρούμενων κατηγοριών) θα διαγραφούν '
                          'και δεν θα δημιουργηθούν ξανά.',
                          style: TextStyle(
                            color: isDark
                                ? ColorsUI.warningDark
                                : ColorsUI.warningLight,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (exclusionsLabel != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: primary.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: primary.withValues(alpha: 0.2)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ExcludeSemantics(
                        child: Icon(
                          Icons.filter_alt_off_rounded,
                          size: 15,
                          color: primary,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          exclusionsLabel,
                          style: TextStyle(
                            color: textSecondary,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),

              // Budget details
              _DialogInfoRow(
                label: 'Όνομα:',
                value: 'Εξοικονόμηση Περιόδου',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
                valueColor: primary,
                bold: true,
              ),
              _DialogInfoRow(
                label: 'Από:',
                value: fmt.format(startDate),
                textPrimary: textPrimary,
                textSecondary: textSecondary,
              ),
              _DialogInfoRow(
                label: 'Έως:',
                value: fmt.format(endDate),
                textPrimary: textPrimary,
                textSecondary: textSecondary,
              ),
              _DialogInfoRow(
                label: 'Στόχος:',
                value:
                    '${NumberDisplay.percent(_lastGoalPct, decimals: 0)} μείωση',
                textPrimary: textPrimary,
                textSecondary: textSecondary,
              ),
              const SizedBox(height: 12),
              Divider(color: ColorsUI.getDivider(brightness), height: 1),
              const SizedBox(height: 12),

              // What will be created
              Text(
                'Θα δημιουργηθούν:',
                style: TextStyle(
                  color: textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 8),

          _DialogBullet(
            icon: Icons.account_tree_rounded,
            text: '$categoryCount προϋπολογισμοί κατηγοριών',
            color: primary,
            textColor: textSecondary,
          ),
          const SizedBox(height: 4),
          _DialogBullet(
            icon: Icons.subdirectory_arrow_right_rounded,
            text: '${results.fold(0, (s, c) => s + c.subcategories.where((s) => s.subcategoryId != '__none__').length)} υποκατηγορίες',
            color: primary,
            textColor: textSecondary,
          ),
              const SizedBox(height: 4),
              _DialogBullet(
                icon: Icons.bar_chart_rounded,
                text: 'Σύνολο: ${_fmtAmt(totalSuggested)}',
                color: isDark ? ColorsUI.successDark : ColorsUI.successLight,
                textColor: textSecondary,
              ),

              const SizedBox(height: 12),

              // Warning if existing budgets could conflict
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: (isDark ? ColorsUI.warningDark : ColorsUI.warningLight)
                      .withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: (isDark ? ColorsUI.warningDark : ColorsUI.warningLight)
                        .withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ExcludeSemantics(
                      child: Icon(
                        Icons.info_outline_rounded,
                        size: 15,
                        color: isDark ? ColorsUI.warningDark : ColorsUI.warningLight,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Οι προϋπολογισμοί θα εμφανιστούν αμέσως στη σελίδα Προϋπολογισμών.',
                        style: TextStyle(
                          color: isDark ? ColorsUI.warningDark : ColorsUI.warningLight,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              'Άκυρο',
              style: TextStyle(color: textSecondary),
            ),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: primary,
              foregroundColor: ColorsUI.getOnPrimary(brightness),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            icon: const ExcludeSemantics(
              child: Icon(Icons.check_rounded, size: 18),
            ),
            label: const Text('Δημιουργία'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await _saveBudgets(
        results: results,
        scope: scope,
        startDate: startDate,
        endDate: endDate,
      );
    }
  }

  Future<void> _saveBudgets({
    required List<_CategoryBudget> results,
    required Stats4BudgetScope scope,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    if (results.isEmpty) return;

    setState(() => _isSavingBudget = true);
    AccessibilityService.announcePolite('Αποθήκευση προϋπολογισμών...');

    try {
      final userId = context.session.userId;
      final budgetsP = context.read<BudgetsProvider>();
      final now = DateTime.now();
      final periodType = _getPeriodTypeString();

      // Η ίδια ομάδα (όνομα + ίδιο εύρος) αντικαθίσταται μαζί με τα νέα
      // budgets σε ένα batch όταν το σύνολο ops ≤499 (ενιαίο atomic commit)·
      // αλλιώς chunks ≤499 με typed/partial έκβαση — καμία διπλή αποθήκευση.
      final replaceUuids = Stats4Policy.replaceableUuids(
        existing: budgetsP.budgets,
        start: startDate,
        end: endDate,
      );

      final createUuids = <String>{};
      final toSave = <BudgetModel>[];

      BudgetModel make({
        required String budgetType,
        String? categoryId,
        String? subcategoryId,
        List<String>? includedSubcategoryIds,
        required double amount,
      }) {
        final uuid = FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .collection('budgets')
            .doc()
            .id;
        createUuids.add(uuid);
        return BudgetModel(
          uuid: uuid,
          userId: userId,
          name: Stats4Policy.budgetName,
          budgetType: budgetType,
          categoryId: categoryId,
          subcategoryId: subcategoryId,
          accountId: null,
          includedAccountIds: scope.includedAccountIds,
          includedSubcategoryIds: includedSubcategoryIds,
          periodType: periodType,
          startDate: startDate,
          endDate: endDate,
          amount: CurrencyFormatter.round(amount),
          currency: 'EUR',
          alertThreshold: 80,
          allowOverspend: true,
          isActive: true,
          createdAt: now,
          updatedAt: now,
          lastModifiedDeviceId: '',
          deleted: false,
        );
      }

      // E135: μόνο κατηγορίες/υποκατηγορίες — κανένα legacy budget «total».
      for (final cat in results) {
        toSave.add(make(
          budgetType: 'category',
          categoryId: cat.categoryId,
          includedSubcategoryIds:
              scope.includedSubcategoryIdsByCategory[cat.categoryId],
          amount: cat.suggestedBudget,
        ));

        for (final sub in cat.subcategories) {
          // Το «Χωρίς υποκατηγορία» δεν είναι πραγματική υποκατηγορία.
          if (sub.subcategoryId == SubcategoryPolicy.withoutSubcategoryKey) {
            continue;
          }
          toSave.add(make(
            budgetType: 'subcategory',
            categoryId: cat.categoryId,
            subcategoryId: sub.subcategoryId,
            amount: sub.suggestedBudget,
          ));
        }
      }

      // Ενιαία διαδρομή αποθήκευσης: όριο 499, optimistic update, typed έκβαση.
      final result = await budgetsP.saveBudgetBatch(
        toSave,
        createUuids: createUuids,
        deleteUuids: replaceUuids,
      );

      if (!mounted) return;

      setState(() {
        _isSavingBudget = false;
        _budgetSaved = result.outcome == WriteOutcome.confirmed;
      });

      AppMessenger.showWriteOutcome(
        context,
        result,
        successText:
            'Οι προϋπολογισμοί δημιουργήθηκαν επιτυχώς στη σελίδα Προϋπολογισμών!',
        failureAction: 'αποθήκευσης',
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSavingBudget = false);
      _showSnack(
        MessagePolicy.fromError(e, action: 'αποθήκευσης'),
        isError: true,
      );
    }
  }

  // ── Date picker helpers ────────────────────

  // Περίοδος Μ.Ο.: μόνο παρελθόν ή σήμερα
  Future<void> _pickAvgStart() async {
    final today = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _avgStart ?? DateTime(today.year, 1, 1),
      firstDate: Stats4Policy.historyFloor,
      lastDate: today,
      helpText: 'Έναρξη περιόδου υπολογισμού μέσων όρων',
    );
    if (picked != null && mounted) {
      setState(() {
        _avgStart = picked;
        if (_avgEnd != null && _avgEnd!.isBefore(picked)) _avgEnd = null;
        _hasCalculated = false;
        _budgetSaved = false;
      });
    }
  }

  Future<void> _pickAvgEnd() async {
    final today = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _avgEnd ?? today,
      firstDate: _avgStart ?? Stats4Policy.historyFloor,
      lastDate: today,
      helpText: 'Λήξη περιόδου υπολογισμού μέσων όρων',
    );
    if (picked != null && mounted) {
      setState(() {
        _avgEnd = picked;
        _hasCalculated = false;
        _budgetSaved = false;
      });
    }
  }

  Future<void> _pickCustomStart() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _customStart ?? DateTime.now().subtract(const Duration(days: 30)),
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      helpText: 'Επιλογή ημερομηνίας έναρξης',
    );
    if (picked != null && mounted) {
      setState(() {
        _customStart = picked;
        if (_customEnd != null && _customEnd!.isBefore(picked)) {
          _customEnd = null;
        }
      });
    }
  }

  Future<void> _pickCustomEnd() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _customEnd ?? DateTime.now(),
      firstDate: _customStart ?? DateTime(2000),
      lastDate: DateTime.now(),
      helpText: 'Επιλογή ημερομηνίας λήξης',
    );
    if (picked != null && mounted) {
      setState(() => _customEnd = picked);
    }
  }

  void _showSnack(String msg, {required bool isError}) {
    if (!mounted) return;
    if (isError) {
      AppMessenger.error(context, msg);
    } else {
      AppMessenger.success(context, msg);
    }
  }

  // ── BUILD ──────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final isDark = brightness == Brightness.dark;
    final bgColor = ColorsUI.getBackground(brightness);
    final cardColor = ColorsUI.getCard(brightness);
    final textPrimary = ColorsUI.getTextPrimary(brightness);
    final textSecondary = ColorsUI.getTextSecondary(brightness);
    final primary = ColorsUI.getPrimary(brightness);

    context.watch<ConnectivityService>();
    // E148: rebuild όταν αλλάζει ο κατάλογος λογαριασμών/κατηγοριών και
    // συγχρονισμός της επιλογής πριν το πρώτο χτίσιμο των checkboxes.
    final accountsP = context.watch<AccountsProvider>();
    final categoriesP = context.watch<CategoriesProvider>();
    _syncSelection(accountsP, categoriesP);
    final accounts = <AccountModel>[
      ...accountsP.accounts,
      ...accountsP.archivedAccounts,
    ];
    final expenseCategories = categoriesP.getCategoriesByType('expense');

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: primary,
        foregroundColor: ColorsUI.getOnPrimary(brightness),
        iconTheme: IconThemeData(color: ColorsUI.getOnPrimary(brightness)),
        title: Semantics(
          header: true,
          child: Text(
            'Στόχος Εξοικονόμησης',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: ColorsUI.getOnPrimary(brightness),
            ),
          ),
        ),
        actions: [
          if (_hasCalculated) ...[
            AccessibilityService.semanticIconButton(
              label: 'Εξαγωγή σε Excel',
              button: IconButton(
                icon: const ExcludeSemantics(
                  child: Icon(Icons.table_view_rounded),
                ),
                tooltip: 'Export Excel',
                onPressed: _exportToExcel,
              ),
            ),
            AccessibilityService.semanticIconButton(
              label: 'Εξαγωγή σε PDF',
              button: IconButton(
                icon: const ExcludeSemantics(
                  child: Icon(Icons.picture_as_pdf_rounded),
                ),
                tooltip: 'Export PDF',
                onPressed: _exportToPdf,
              ),
            ),
          ],
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final maxWidth = constraints.maxWidth > 900
                ? 860.0
                : constraints.maxWidth > 600
                ? constraints.maxWidth * 0.9
                : constraints.maxWidth;
            final hPad = constraints.maxWidth > 600 ? 24.0 : 12.0;

            return Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth),
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [

                      // ── Offline banner ──────────────────────
                      // if (connectivity.isOffline)
                      //   Semantics(
                      //     liveRegion: true,
                      //     child: Container(
                      //       margin: const EdgeInsets.only(bottom: 10),
                      //       padding: const EdgeInsets.symmetric(
                      //           horizontal: 12, vertical: 8),
                      //       decoration: BoxDecoration(
                      //         color: ColorsUI.warningLight.withValues(alpha: 0.15),
                      //         borderRadius: BorderRadius.circular(8),
                      //         border: Border.all(
                      //             color: ColorsUI.warningLight
                      //                 .withValues(alpha: 0.5)),
                      //       ),
                      //       child: Row(
                      //         children: [
                      //           Icon(Icons.wifi_off_rounded,
                      //               color: isDark
                      //                   ? ColorsUI.warningDark
                      //                   : ColorsUI.warningLight,
                      //               size: 18),
                      //           const SizedBox(width: 8),
                      //           Expanded(
                      //             child: Text(
                      //               'Εκτός σύνδεσης — τα δεδομένα ενδέχεται να μην είναι ενημερωμένα.',
                      //               style: TextStyle(
                      //                 color: isDark
                      //                     ? ColorsUI.warningDark
                      //                     : ColorsUI.warningLight,
                      //                 fontSize: 12,
                      //               ),
                      //             ),
                      //           ),
                      //         ],
                      //       ),
                      //     ),
                      //   ),

                      // ── Κάρτα Παραμέτρων ───────────────────
                      _buildParamsCard(
                        cardColor: cardColor,
                        textPrimary: textPrimary,
                        textSecondary: textSecondary,
                        primary: primary,
                        isDark: isDark,
                        brightness: brightness,
                        accounts: accounts,
                        expenseCategories: expenseCategories,
                        categoriesProvider: categoriesP,
                      ),

                      const SizedBox(height: 16),

                      // ── Error message ───────────────────────
                      if (_errorMsg != null)
                        Semantics(
                          liveRegion: true,
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: ColorsUI.errorLight.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                  color: ColorsUI.errorLight
                                      .withValues(alpha: 0.4)),
                            ),
                            child: Row(
                              children: [
                                ExcludeSemantics(
                                  child: Icon(Icons.error_outline,
                                      color: isDark
                                          ? ColorsUI.errorDark
                                          : ColorsUI.errorLight,
                                      size: 18),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _errorMsg!,
                                    style: TextStyle(
                                      color: isDark
                                          ? ColorsUI.errorDark
                                          : ColorsUI.errorLight,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                      // ── Loading ─────────────────────────────
                      if (_isLoading)
                          Semantics(
                            liveRegion: true,
                            label: 'Γίνεται υπολογισμός. Ανάλυση ιστορικών δεδομένων.',
                            child: const Padding(
                              padding: EdgeInsets.symmetric(vertical: 40),
                              child: Center(
                                child: Column(
                                  children: [
                                    ExcludeSemantics(
                                      child: CircularProgressIndicator(),
                                    ),
                                    SizedBox(height: 16),
                                    ExcludeSemantics(
                                      child: Text('Ανάλυση ιστορικών δεδομένων...'),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),

                      // ── Results ─────────────────────────────
                      if (_hasCalculated && !_isLoading)
                        _buildResults(
                          cardColor: cardColor,
                          textPrimary: textPrimary,
                          textSecondary: textSecondary,
                          primary: primary,
                          isDark: isDark,
                          brightness: brightness,
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
  // ════════════════════════════════════════════
  // ΚΆΡΤΑ ΠΑΡΑΜΈΤΡΩΝ
  // ════════════════════════════════════════════
  Widget _buildParamsCard({
    required Color cardColor,
    required Color textPrimary,
    required Color textSecondary,
    required Color primary,
    required bool isDark,
    required Brightness brightness,
    required List<AccountModel> accounts,
    required List<CategoryModel> expenseCategories,
    required CategoriesProvider categoriesProvider,
  }) {
    final dividerColor = ColorsUI.getDivider(brightness);

    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: isDark ? ColorsUI.shadowDark : ColorsUI.shadowLight,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ExcludeSemantics(
                child: Icon(Icons.savings_rounded, color: primary, size: 22),
              ),
              const SizedBox(width: 8),
              Semantics(
                header: true,
                child: Text(
                  'Παράμετροι Στόχου',
                  style: TextStyle(
                    color: textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),
          ExcludeSemantics(
            child: Divider(color: dividerColor, height: 1),
          ),
          const SizedBox(height: 16),

          // ── Περίοδος Υπολογισμού Μ.Ο. (ιστορικό) ──
          Text(
            'Περίοδος Υπολογισμού Μέσων Όρων',
            style: TextStyle(
              color: textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Το ιστορικό διάστημα στο οποίο θα υπολογιστεί ο μέσος όρος εξόδων',
            style: TextStyle(color: textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 10),
          Semantics(
            label: 'Επιλογή περιόδου υπολογισμού μέσων όρων',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _PeriodChip(
                  label: 'Όλο το Ιστορικό',
                  selected:
                      _avgWindowType == Stats4AverageWindowType.allHistory,
                  onTap: () =>
                      _selectAvgWindow(Stats4AverageWindowType.allHistory),
                  primary: primary,
                  textPrimary: textPrimary,
                  isDark: isDark,
                ),
                _PeriodChip(
                  label: 'Τρέχον Έτος',
                  selected:
                      _avgWindowType == Stats4AverageWindowType.currentYear,
                  onTap: () =>
                      _selectAvgWindow(Stats4AverageWindowType.currentYear),
                  primary: primary,
                  textPrimary: textPrimary,
                  isDark: isDark,
                ),
                _PeriodChip(
                  label: 'Προσαρμογή',
                  selected: _avgWindowType == Stats4AverageWindowType.custom,
                  onTap: () =>
                      _selectAvgWindow(Stats4AverageWindowType.custom),
                  primary: primary,
                  textPrimary: textPrimary,
                  isDark: isDark,
                ),
              ],
            ),
          ),

          if (_avgWindowType == Stats4AverageWindowType.custom) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _DateButton(
                    label: 'Από',
                    date: _avgStart,
                    onTap: _pickAvgStart,
                    primary: primary,
                    textPrimary: textPrimary,
                    textSecondary: textSecondary,
                    isDark: isDark,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _DateButton(
                    label: 'Έως',
                    date: _avgEnd,
                    onTap: _pickAvgEnd,
                    primary: primary,
                    textPrimary: textPrimary,
                    textSecondary: textSecondary,
                    isDark: isDark,
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: 20),
          ExcludeSemantics(
            child: Divider(color: dividerColor, height: 1),
          ),
          const SizedBox(height: 16),

          Text(
            'Χρονική Περίοδος Στόχου',
            style: TextStyle(
              color: textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 10),

          Semantics(
            label: 'Επιλογή χρονικής περιόδου',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _PeriodChip(
                  label: 'Εβδομάδα',
                  selected: _selectedPeriodType == _PeriodType.week,
                  onTap: () => setState(() {
                    _selectedPeriodType = _PeriodType.week;
                    _hasCalculated = false;
                    _budgetSaved = false;
                  }),
                  primary: primary,
                  textPrimary: textPrimary,
                  isDark: isDark,
                ),
                _PeriodChip(
                  label: 'Μήνας',
                  selected: _selectedPeriodType == _PeriodType.month,
                  onTap: () => setState(() {
                    _selectedPeriodType = _PeriodType.month;
                    _hasCalculated = false;
                    _budgetSaved = false;
                  }),
                  primary: primary,
                  textPrimary: textPrimary,
                  isDark: isDark,
                ),
                _PeriodChip(
                  label: 'Έτος',
                  selected: _selectedPeriodType == _PeriodType.year,
                  onTap: () => setState(() {
                    _selectedPeriodType = _PeriodType.year;
                    _hasCalculated = false;
                    _budgetSaved = false;
                  }),
                  primary: primary,
                  textPrimary: textPrimary,
                  isDark: isDark,
                ),
                _PeriodChip(
                  label: 'Προσαρμοσμένο',
                  selected: _selectedPeriodType == _PeriodType.custom,
                  onTap: () => setState(() {
                    _selectedPeriodType = _PeriodType.custom;
                    _hasCalculated = false;
                    _budgetSaved = false;
                  }),
                  primary: primary,
                  textPrimary: textPrimary,
                  isDark: isDark,
                ),
              ],
            ),
          ),

          if (_selectedPeriodType == _PeriodType.custom) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _DateButton(
                    label: 'Από',
                    date: _customStart,
                    onTap: _pickCustomStart,
                    primary: primary,
                    textPrimary: textPrimary,
                    textSecondary: textSecondary,
                    isDark: isDark,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _DateButton(
                    label: 'Έως',
                    date: _customEnd,
                    onTap: _pickCustomEnd,
                    primary: primary,
                    textPrimary: textPrimary,
                    textSecondary: textSecondary,
                    isDark: isDark,
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: 20),
          ExcludeSemantics(
            child: Divider(color: dividerColor, height: 1),
          ),
          const SizedBox(height: 16),

          Text(
            'Στόχος Εξοικονόμησης (%)',
            style: TextStyle(
              color: textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Εισάγετε το ποσοστό μείωσης εξόδων που θέλετε να επιτύχετε',
            style: TextStyle(color: textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 10),

          Row(
            children: [
              Expanded(
                child: Semantics(
                  label: 'Ρυθμιστικό στόχου εξοικονόμησης',
                  child: Slider(
                    value: _savingsGoalPct.clamp(1, 50),
                    min: 1,
                    max: 50,
                    divisions: 49,
                    activeColor: primary,
                    onChanged: (v) {
                      final rounded = v.round().toDouble();
                      setState(() {
                        _savingsGoalPct = rounded;
                        _goalController.text = rounded.toStringAsFixed(0);
                        _hasCalculated = false;
                        _budgetSaved = false;
                      });
                    },
                  ),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 80,
                child: Semantics(
                  label: 'Εισαγωγή ποσοστού στόχου',
                  child: TextField(
                    controller: _goalController,
                    keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      suffixText: '%',
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: primary, width: 2),
                      ),
                    ),
                    style: TextStyle(
                        color: textPrimary, fontWeight: FontWeight.bold),
                    onChanged: (v) {
                      final parsed = validateAmountInput(
                        v,
                        AmountFieldPolicy.percentage,
                      );
                      if (parsed is AmountValid) {
                        setState(() {
                          _savingsGoalPct = parsed.value;
                          _hasCalculated = false;
                          _budgetSaved = false;
                        });
                      }
                    },
                  ),
                ),
              ),
            ],
          ),

          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(left: 16),
              child: Text(
                'Στόχος: '
                '${NumberDisplay.percent(_savingsGoalPct, decimals: 0)} '
                'μείωση εξόδων',
                style: TextStyle(
                  color: primary,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
          ),

          const SizedBox(height: 20),
          ExcludeSemantics(
            child: Divider(color: dividerColor, height: 1),
          ),
          const SizedBox(height: 16),

          // ── Επιλογή λογαριασμών/κατηγοριών/υποκατηγοριών (E148) ──
          Text(
            'Επιλογή για τον Υπολογισμό',
            style: TextStyle(
              color: textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Οι μη επιλεγμένοι λογαριασμοί, κατηγορίες και υποκατηγορίες '
            'εξαιρούνται από την πρόβλεψη και δεν δημιουργούνται budgets.',
            style: TextStyle(color: textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 10),
          Text(
            'Λογαριασμοί',
            style: TextStyle(
              color: textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
          if (accounts.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(
                'Δεν υπάρχουν διαθέσιμοι λογαριασμοί.',
                style: TextStyle(color: textSecondary, fontSize: 12),
              ),
            )
          else
            ...accounts.map((acc) {
              final selected = _selection.selectedAccounts[acc.uuid] ?? false;
              final balanceText =
                  'Υπόλοιπο: ${CurrencyFormatter.format(acc.currentBalance)}';
              return Material(
                type: MaterialType.transparency,
                child: CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  activeColor: primary,
                  title: Text(
                    acc.name,
                    style: TextStyle(color: textPrimary, fontSize: 13),
                  ),
                  subtitle: Text(
                    acc.isArchived
                        ? '$balanceText · Αρχειοθετημένος'
                        : balanceText,
                    style: TextStyle(color: textSecondary, fontSize: 11),
                  ),
                  value: selected,
                  onChanged: (val) =>
                      _onAccountSelectionChanged(acc.uuid, val ?? false),
                ),
              );
            }),
          const SizedBox(height: 10),
          Text(
            'Κατηγορίες & Υποκατηγορίες Εξόδων',
            style: TextStyle(
              color: textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
          if (expenseCategories.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Text(
                'Δεν υπάρχουν κατηγορίες εξόδων.',
                style: TextStyle(color: textSecondary, fontSize: 12),
              ),
            )
          else
            ...expenseCategories.map((cat) {
              final catSelected =
                  _selection.selectedCategories[cat.uuid] ?? false;
              final subs =
                  categoriesProvider.getSubcategoriesForCategory(cat.uuid);
              final isExpanded = _expandedCategories[cat.uuid] ?? false;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Material(
                          type: MaterialType.transparency,
                          child: CheckboxListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            activeColor: primary,
                            title: Text(
                              cat.name,
                              style: TextStyle(
                                color: textPrimary,
                                fontSize: 13,
                              ),
                            ),
                            value: catSelected,
                            onChanged: (val) => _onCategorySelectionChanged(
                              cat.uuid,
                              val ?? false,
                              subs.map((s) => s.uuid),
                            ),
                          ),
                        ),
                      ),
                      if (subs.isNotEmpty)
                        AccessibilityService.semanticIconButton(
                          label: isExpanded
                              ? 'Σύμπτυξη κατηγορίας ${cat.name}'
                              : 'Ανάπτυξη κατηγορίας ${cat.name}',
                          button: IconButton(
                            icon: ExcludeSemantics(
                              child: Icon(
                                isExpanded
                                    ? Icons.keyboard_arrow_up
                                    : Icons.keyboard_arrow_down,
                                color: primary,
                              ),
                            ),
                            onPressed: () =>
                                _toggleCategoryExpansion(cat.uuid),
                          ),
                        ),
                    ],
                  ),
                  if (isExpanded && subs.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(left: 24.0),
                      child: Column(
                        children: [
                          ...subs.map((s) {
                            final selected = _selection
                                    .selectedSubcategories[cat.uuid]?[s.uuid] ??
                                false;
                            return Material(
                              type: MaterialType.transparency,
                              child: CheckboxListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                controlAffinity:
                                    ListTileControlAffinity.leading,
                                activeColor: primary,
                                title: Text(
                                  s.name,
                                  style: TextStyle(
                                    color: textPrimary,
                                    fontSize: 12,
                                  ),
                                ),
                                value: selected,
                                onChanged: (val) =>
                                    _onSubcategorySelectionChanged(
                                  cat.uuid,
                                  s.uuid,
                                  val ?? false,
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                ],
              );
            }),

          const SizedBox(height: 20),
          ExcludeSemantics(
            child: Divider(color: dividerColor, height: 1),
          ),
          const SizedBox(height: 16),

          SizedBox(
            width: double.infinity,
            height: 48,
            child: AccessibilityService.semanticMaterialButton(
              label: 'Εκτέλεση υπολογισμού στόχου εξοικονόμησης',
              button: ElevatedButton.icon(
                onPressed: _isLoading ? null : _calculate,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primary,
                  foregroundColor: ColorsUI.getOnPrimary(brightness),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const ExcludeSemantics(
                  child: Icon(Icons.calculate_rounded),
                ),
                label: Text(
                  _isLoading ? 'Υπολογισμός...' : 'Υπολόγισε Στόχο',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ════════════════════════════════════════════
  // ΑΠΟΤΕΛΈΣΜΑΤΑ
  // ════════════════════════════════════════════
  Widget _buildResults({
    required Color cardColor,
    required Color textPrimary,
    required Color textSecondary,
    required Color primary,
    required bool isDark,
    required Brightness brightness,
  }) {
    final totalSuggested = _results.fold(0.0, (s, r) => s + r.suggestedBudget);
    final totalHistAvg =
    _results.fold(0.0, (s, r) => s + r.historicalAvgPerDay * _periodDays);
    final saving = totalHistAvg - totalSuggested;
    final successColor = isDark ? ColorsUI.successDark : ColorsUI.successLight;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [

        // ── Summary Card ───────────────────────
        Semantics(
          label: 'Σύνοψη αποτελεσμάτων',
          child: Container(
            decoration: BoxDecoration(
              color: primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: primary.withValues(alpha: 0.3)),
            ),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ExcludeSemantics(
                      child: Icon(Icons.insights_rounded, color: primary, size: 20),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          'Σύνοψη Πρόβλεψης',
                          style: TextStyle(
                            color: textPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _SummaryRow(
                  label: 'Χρονική Περίοδος:',
                  value: _periodLabel,
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                ),
                _SummaryRow(
                  label: 'Περίοδος Μ.Ο.:',
                  value: '$_windowLabel ($_totalHistoricalDays ημέρες)',
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                ),
                _SummaryRow(
                  label: 'Στόχος Εξοικονόμησης:',
                  value: NumberDisplay.percent(_lastGoalPct, decimals: 0),
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                  valueColor: primary,
                ),
                if (_exclusionsLabel != null) ...[
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ExcludeSemantics(
                        child: Icon(
                          Icons.filter_alt_off_rounded,
                          size: 15,
                          color: isDark
                              ? ColorsUI.warningDark
                              : ColorsUI.warningLight,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _exclusionsLabel!,
                          style: TextStyle(
                            color: isDark
                                ? ColorsUI.warningDark
                                : ColorsUI.warningLight,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 8),
                Divider(color: ColorsUI.getDivider(brightness), height: 1),
                const SizedBox(height: 8),
                _SummaryRow(
                  label: 'Μέσος Όρος Εξόδων (περίοδος):',
                  value: _fmtAmt(totalHistAvg),
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                  valueColor:
                  isDark ? ColorsUI.expenseDark : ColorsUI.expenseLight,
                  bold: true,
                ),
                _SummaryRow(
                  label: 'Προτεινόμενο Ανώτατο Όριο:',
                  value: _fmtAmt(totalSuggested),
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                  valueColor: successColor,
                  bold: true,
                ),
                _SummaryRow(
                  label: 'Εξοικονόμηση (στόχος):',
                  value: _fmtAmt(saving),
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                  valueColor: successColor,
                  bold: true,
                ),
                if (_totalHistoricalDays < Stats4Policy.shortWindowDays) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Λίγα δεδομένα (λιγότερες από ${Stats4Policy.shortWindowDays} '
                    'ημέρες): οι προτάσεις μπορεί να μην είναι αντιπροσωπευτικές.',
                    style: TextStyle(color: textSecondary, fontSize: 12),
                  ),
                ],
              ],
            ),
          ),
        ),

        const SizedBox(height: 14),

        // ── Κουμπί Αποθήκευσης ως Προϋπολογισμός ──────────
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          decoration: BoxDecoration(
            color: _budgetSaved
                ? successColor.withValues(alpha: 0.1)
                : primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _budgetSaved
                  ? successColor.withValues(alpha: 0.5)
                  : primary.withValues(alpha: 0.35),
              width: 1.5,
            ),
          ),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ExcludeSemantics(
                    child: Icon(
                      _budgetSaved
                          ? Icons.check_circle_rounded
                          : Icons.account_balance_wallet_rounded,
                      color: _budgetSaved ? successColor : primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _budgetSaved
                              ? 'Προϋπολογισμός Δημιουργήθηκε!'
                              : 'Δημιουργία Προϋπολογισμού',
                          style: TextStyle(
                            color: _budgetSaved ? successColor : textPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _budgetSaved
                              ? 'Ο προϋπολογισμός "Εξοικονόμηση Περιόδου" εμφανίζεται τώρα στη σελίδα Προϋπολογισμών.'
                              : 'Αποθηκεύστε αυτόματα το αποτέλεσμα ως προϋπολογισμό "Εξοικονόμηση Περιόδου" για να το παρακολουθείτε.',
                          style: TextStyle(
                            color: textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (!_budgetSaved) ...[
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: AccessibilityService.semanticMaterialButton(
                    label: _isSavingBudget
                        ? 'Αποθήκευση προϋπολογισμού σε εξέλιξη'
                        : 'Αποθήκευση ως προϋπολογισμός Εξοικονόμηση Περιόδου',
                    button: ElevatedButton.icon(
                      onPressed: _isSavingBudget
                          ? null
                          : _showSaveBudgetDialog,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primary,
                        foregroundColor: ColorsUI.getOnPrimary(brightness),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                        elevation: 2,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                      ),
                      icon: _isSavingBudget
                          ? ExcludeSemantics(
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: ColorsUI.getOnPrimary(brightness),
                          ),
                        ),
                      )
                          : const ExcludeSemantics(
                        child: Icon(Icons.add_chart_rounded, size: 18),
                      ),
                      label: Text(
                        _isSavingBudget
                            ? 'Αποθήκευση...'
                            : 'Αποθήκευση ως Προϋπολογισμός',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                ),
              ] else ...[
                const SizedBox(height: 10),
                // "Νέος υπολογισμός" link
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () {
                      setState(() {
                        _hasCalculated = false;
                        _budgetSaved = false;
                        _results = [];
                      });
                    },
                    icon: ExcludeSemantics(
                      child: Icon(Icons.refresh_rounded,
                          size: 16, color: primary),
                    ),
                    label: Text(
                      'Νέος υπολογισμός',
                      style: TextStyle(color: primary, fontSize: 12),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 14),

        // ── Επεξήγηση ───────────────────────────
        Semantics(
          label: 'Επεξήγηση αποτελεσμάτων',
          child: Container(
            padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: isDark
                  ? ColorsUI.infoDark.withValues(alpha: 0.1)
                  : ColorsUI.infoLight.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isDark
                    ? ColorsUI.infoDark.withValues(alpha: 0.3)
                    : ColorsUI.infoLight.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Icon(
                    Icons.info_outline_rounded,
                    size: 16,
                    color: isDark ? ColorsUI.infoDark : ColorsUI.infoLight,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Τα παρακάτω ποσά είναι τα ΑΝΩΤΑΤΑ ΟΡΙΑ δαπάνης ανά κατηγορία για '
                        'τη επιλεγμένη περίοδο. Εάν τηρηθούν, θα επιτύχετε '
                        '${NumberDisplay.percent(_lastGoalPct, decimals: 0)} '
                        'μείωση εξόδων σε σχέση με '
                        'τον ιστορικό μέσο όρο.',
                    style: TextStyle(
                      color: isDark ? ColorsUI.infoDark : ColorsUI.infoLight,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 14),

        // ── Κεφαλίδα πίνακα ─────────────────────
        Semantics(
          header: true,
          label: 'Πίνακας αποτελεσμάτων ανά κατηγορία',
          child: _TableHeader(isDark: isDark, primary: primary),
        ),

        const SizedBox(height: 4),

        // ── Γραμμές κατηγοριών ──────────────────
        ..._results.asMap().entries.map((entry) {
          final idx = entry.key;
          final cat = entry.value;
          final isEven = idx % 2 == 0;
          final rowBg =
          isEven ? cardColor : cardColor.withValues(alpha: 0.7);
          final isExpanded =
              _expandedCategories[cat.categoryId] ?? false;

          return Semantics(
            label: 'Κατηγορία ${cat.categoryName}',
            child: _CategoryRow(
              cat: cat,
              isExpanded: isExpanded,
              rowBg: rowBg,
              textPrimary: textPrimary,
              textSecondary: textSecondary,
              isDark: isDark,
              primary: primary,
              brightness: brightness,
              periodDays: _periodDays,
              fmtAmt: _fmtAmt,
              showUncategorizedNote: cat.hasUncategorizedExpenses && cat.realSubcategoryCount == 0,
              onToggle: () {
                setState(() {
                  _expandedCategories[cat.categoryId] = !isExpanded;
                });
                AccessibilityService.announcePolite(
                  isExpanded
                      ? 'Έκλεισε η κατηγορία ${cat.categoryName}'
                      : 'Άνοιξε η κατηγορία ${cat.categoryName}',
                );
              },
            ),
          );
        }),

        const SizedBox(height: 8),

        // ── Σύνολο ──────────────────────────────
        _TotalRow(
          totalSuggested: totalSuggested,
          totalHistAvg: totalHistAvg,
          isDark: isDark,
          primary: primary,
          textPrimary: textPrimary,
          fmtAmt: _fmtAmt,
        ),

        const SizedBox(height: 20),

        // ── Export Buttons ───────────────────────
        Row(
          children: [
            Expanded(
              child: AccessibilityService.semanticMaterialButton(
                label: 'Εξαγωγή σε Excel',
                button: OutlinedButton.icon(
                  onPressed: _exportToExcel,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: primary,
                    side: BorderSide(color: primary),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  icon: const ExcludeSemantics(
                    child: Icon(Icons.table_view_rounded, size: 18),
                  ),
                  label: const Text('Export Excel'),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AccessibilityService.semanticMaterialButton(
                label: 'Εξαγωγή σε PDF',
                button: OutlinedButton.icon(
                  onPressed: _exportToPdf,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: primary,
                    side: BorderSide(color: primary),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  icon: const ExcludeSemantics(
                    child: Icon(Icons.picture_as_pdf_rounded, size: 18),
                  ),
                  label: const Text('Export PDF'),
                ),
              ),
            ),
          ],
        ),

        const SizedBox(height: 24),
      ],
    );
  }
  // ════════════════════════════════════════════
  // EXPORT TO EXCEL
  // ════════════════════════════════════════════
  Future<void> _exportToExcel() async {
    if (_lastResults.isEmpty) {
      _showSnack('Δεν υπάρχουν δεδομένα για εξαγωγή.', isError: true);
      return;
    }

    AccessibilityService.announcePolite('Δημιουργία αρχείου Excel...');

    try {
      final excel = Excel.createExcel();
      for (final name in excel.sheets.keys.toList()) {
        excel.delete(name);
      }

      const sheetName = 'Στόχος Εξοικονόμησης';
      final sheet = excel[sheetName];
      excel.setDefaultSheet(sheetName);

      final now = DateTime.now();
      final dtFmt = DateFormat('dd/MM/yyyy HH:mm');

      sheet.appendRow([TextCellValue('Στόχος Εξοικονόμησης — Πρόβλεψη Δαπανών')]);
      sheet.appendRow([TextCellValue('Περίοδος:'), TextCellValue(_lastPeriodLabel)]);
      sheet.appendRow([
        TextCellValue('Στόχος μείωσης:'),
        TextCellValue(NumberDisplay.percent(_lastGoalPct, decimals: 0)),
      ]);
      sheet.appendRow([
        TextCellValue('Ιστορικό δεδομένων:'),
        TextCellValue('$_totalHistoricalDays ημέρες'),
      ]);
      sheet.appendRow([
        TextCellValue('Ημερομηνία εξαγωγής:'),
        TextCellValue(dtFmt.format(now)),
      ]);
      final exclusionsText =
          Stats4Policy.exclusionsLabel(_lastExclusionLabels, max: 10);
      if (exclusionsText != null) {
        sheet.appendRow([TextCellValue(exclusionsText)]);
      }
      sheet.appendRow([TextCellValue('')]);

      sheet.appendRow([
        TextCellValue('ΚΑΤΗΓΟΡΙΑ'),
        TextCellValue('ΥΠΟΚΑΤΗΓΟΡΙΑ'),
        TextCellValue('ΜΕΣΟΣ ΟΡΟΣ ΗΜΕΡΑΣ (€)'),
        TextCellValue('ΜΕΣΟΣ ΟΡΟΣ ΠΕΡΙΟΔΟΥ (€)'),
        TextCellValue('ΑΝΩΤΑΤΟ ΟΡΙΟ (€)'),
        TextCellValue('ΕΞΟΙΚΟΝΟΜΗΣΗ (€)'),
      ]);

      double totalHistAvg = 0;
      double totalSuggested = 0;

      for (final cat in _lastResults) {
        final catHistPeriod = cat.historicalAvgPerDay * _periodDays;
        totalHistAvg += catHistPeriod;
        totalSuggested += cat.suggestedBudget;

        sheet.appendRow([
          TextCellValue(cat.categoryName),
          TextCellValue('— ΣΥΝΟΛΟ ΚΑΤΗΓΟΡΙΑΣ —'),
          TextCellValue(CurrencyFormatter.format(cat.historicalAvgPerDay)),
          TextCellValue(CurrencyFormatter.format(catHistPeriod)),
          TextCellValue(CurrencyFormatter.format(cat.suggestedBudget)),
          TextCellValue(CurrencyFormatter.format(catHistPeriod - cat.suggestedBudget)),
        ]);

        for (final sub in cat.subcategories) {
          final subHistPeriod = sub.historicalAvgPerDay * _periodDays;
          sheet.appendRow([
            TextCellValue(''),
            TextCellValue('  › ${sub.subcategoryName}'),
            TextCellValue(CurrencyFormatter.format(sub.historicalAvgPerDay)),
            TextCellValue(CurrencyFormatter.format(subHistPeriod)),
            TextCellValue(CurrencyFormatter.format(sub.suggestedBudget)),
            TextCellValue(CurrencyFormatter.format(subHistPeriod - sub.suggestedBudget)),
          ]);
        }
      }

      sheet.appendRow([TextCellValue('')]);
      sheet.appendRow([
        TextCellValue('ΣΥΝΟΛΟ'),
        TextCellValue(''),
        TextCellValue(''),
        TextCellValue(CurrencyFormatter.format(totalHistAvg)),
        TextCellValue(CurrencyFormatter.format(totalSuggested)),
        TextCellValue(CurrencyFormatter.format(totalHistAvg - totalSuggested)),
      ]);

      final bytes = excel.encode();
      if (bytes == null) {
        _showSnack('Σφάλμα δημιουργίας Excel.', isError: true);
        return;
      }

      final ts = DateFormat('yyyyMMdd_HHmm').format(now);
      final fileName = 'Στόχος_Εξοικονόμησης_$ts.xlsx';

      final savePath = await FilePicker.platform.saveFile(
        dialogTitle: 'Αποθήκευση Excel',
        fileName: fileName,
        type: FileType.custom,
        allowedExtensions: ['xlsx'],
        bytes: Uint8List.fromList(bytes),
      );

      if (savePath == null) return;
      if (!mounted) return;

      _showSnack('Το Excel αποθηκεύτηκε επιτυχώς!', isError: false);
    } catch (e) {
      if (!mounted) return;
      _showSnack(
        MessagePolicy.fromError(e, action: 'εξαγωγής Excel'),
        isError: true,
      );
    }
  }

  // ════════════════════════════════════════════
  // EXPORT TO PDF
  // ════════════════════════════════════════════
  Future<void> _exportToPdf() async {
    if (_lastResults.isEmpty) {
      _showSnack('Δεν υπάρχουν δεδομένα για εξαγωγή.', isError: true);
      return;
    }

    AccessibilityService.announcePolite('Δημιουργία αρχείου PDF...');

    try {
      final ttf = pw.Font.ttf(
        await rootBundle.load('assets/fonts/NotoSans-Regular.ttf'),
      );
      final ttfBold = pw.Font.ttf(
        await rootBundle.load('assets/fonts/NotoSans-Bold.ttf'),
      );

      final pdf = pw.Document();
      final now = DateTime.now();
      final dtFmt = DateFormat('dd/MM/yyyy HH:mm');
      final exclusionsText =
          Stats4Policy.exclusionsLabel(_lastExclusionLabels, max: 10);

      double totalHistAvg = _lastResults.fold(
          0.0, (s, r) => s + r.historicalAvgPerDay * _periodDays);
      double totalSuggested =
      _lastResults.fold(0.0, (s, r) => s + r.suggestedBudget);
      double totalSaving = totalHistAvg - totalSuggested;

      final pw.TextStyle headerStyle = pw.TextStyle(
        font: ttfBold, fontSize: 9, fontWeight: pw.FontWeight.bold,
        color: PdfColors.white,
      );
      final pw.TextStyle cellStyle = pw.TextStyle(font: ttf, fontSize: 8);
      final pw.TextStyle catStyle = pw.TextStyle(
        font: ttfBold, fontSize: 9, fontWeight: pw.FontWeight.bold,
      );
      final pw.TextStyle subStyle = pw.TextStyle(font: ttf, fontSize: 8);
      final pw.TextStyle totalStyle = pw.TextStyle(
        font: ttfBold, fontSize: 9, fontWeight: pw.FontWeight.bold,
      );

      pw.Widget buildCell(String text, pw.TextStyle style,
          {pw.Alignment align = pw.Alignment.centerRight, PdfColor? bg}) {
        return pw.Container(
          color: bg,
          padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 5),
          child: pw.Align(
            alignment: align,
            child: pw.Text(text, style: style),
          ),
        );
      }

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(24),
          theme: pw.ThemeData.withFont(
            base: ttf, bold: ttfBold, italic: ttf, boldItalic: ttfBold,
          ),
          header: (context) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Στόχος Εξοικονόμησης — Πρόβλεψη Δαπανών',
                style: pw.TextStyle(
                    font: ttfBold, fontSize: 15, fontWeight: pw.FontWeight.bold),
              ),
              pw.SizedBox(height: 4),
              pw.Row(children: [
                pw.Text('Περίοδος: ', style: pw.TextStyle(font: ttfBold, fontSize: 9)),
                pw.Text(_lastPeriodLabel, style: pw.TextStyle(font: ttf, fontSize: 9)),
                pw.SizedBox(width: 20),
                pw.Text('Στόχος: ', style: pw.TextStyle(font: ttfBold, fontSize: 9)),
                pw.Text(
                  '${NumberDisplay.percent(_lastGoalPct, decimals: 0)} μείωση',
                    style: pw.TextStyle(font: ttf, fontSize: 9)),
                pw.SizedBox(width: 20),
                pw.Text('Ιστορικό: ', style: pw.TextStyle(font: ttfBold, fontSize: 9)),
                pw.Text('$_totalHistoricalDays ημέρες',
                    style: pw.TextStyle(font: ttf, fontSize: 9)),
              ]),
              pw.SizedBox(height: 2),
              pw.Text('Εξαγωγή: ${dtFmt.format(now)}',
                  style: pw.TextStyle(
                      font: ttf, fontSize: 8, color: PdfColors.grey600)),
              if (exclusionsText != null) ...[
                pw.SizedBox(height: 2),
                pw.Text(
                  exclusionsText,
                  style: pw.TextStyle(font: ttfBold, fontSize: 8),
                ),
              ],
              pw.Divider(thickness: 0.8),
              pw.SizedBox(height: 4),
            ],
          ),
          build: (context) {
            final content = <pw.Widget>[];

            content.add(
              pw.Container(
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#EDE7F6'),
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                  children: [
                    pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                      pw.Text('Μέσος Όρος Περιόδου',
                          style: pw.TextStyle(font: ttf, fontSize: 8)),
                      pw.Text(CurrencyFormatter.format(totalHistAvg),
                          style: pw.TextStyle(
                              font: ttfBold, fontSize: 11,
                              color: PdfColor.fromHex('#C62828'))),
                    ]),
                    pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                      pw.Text('Ανώτατο Όριο (Στόχος)',
                          style: pw.TextStyle(font: ttf, fontSize: 8)),
                      pw.Text(CurrencyFormatter.format(totalSuggested),
                          style: pw.TextStyle(
                              font: ttfBold, fontSize: 11,
                              color: PdfColor.fromHex('#2E7D32'))),
                    ]),
                    pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                      pw.Text('Εξοικονόμηση', style: pw.TextStyle(font: ttf, fontSize: 8)),
                      pw.Text(CurrencyFormatter.format(totalSaving),
                          style: pw.TextStyle(
                              font: ttfBold, fontSize: 11,
                              color: PdfColor.fromHex('#2E7D32'))),
                    ]),
                  ],
                ),
              ),
            );
            content.add(pw.SizedBox(height: 12));

            const colWidths = {
              0: pw.FlexColumnWidth(2.5),
              1: pw.FlexColumnWidth(2.0),
              2: pw.FlexColumnWidth(1.6),
              3: pw.FlexColumnWidth(1.6),
              4: pw.FlexColumnWidth(1.6),
            };

            final tableRows = <pw.TableRow>[];
            tableRows.add(pw.TableRow(
              decoration: pw.BoxDecoration(color: PdfColor.fromHex('#6750A4')),
              children: [
                buildCell('ΚΑΤΗΓΟΡΙΑ', headerStyle, align: pw.Alignment.centerLeft),
                buildCell('ΥΠΟΚΑΤΗΓΟΡΙΑ', headerStyle, align: pw.Alignment.centerLeft),
                buildCell('ΜΕΣΟΣ ΟΡ. ΠΕΡΙΟΔΟΥ', headerStyle),
                buildCell('ΑΝΩΤΑΤΟ ΟΡΙΟ', headerStyle),
                buildCell('ΕΞΟΙΚΟΝΟΜΗΣΗ', headerStyle),
              ],
            ));

            int rowIdx = 0;
            for (final cat in _lastResults) {
              final catHistPeriod = cat.historicalAvgPerDay * _periodDays;
              final catSaving = catHistPeriod - cat.suggestedBudget;
              final catBg = rowIdx % 2 == 0
                  ? PdfColor.fromHex('#F3EFF9')
                  : PdfColor.fromHex('#FAFAFA');

              tableRows.add(pw.TableRow(
                decoration: pw.BoxDecoration(color: catBg),
                children: [
                  buildCell(cat.categoryName, catStyle,
                      align: pw.Alignment.centerLeft, bg: catBg),
                  buildCell('—', cellStyle,
                      align: pw.Alignment.centerLeft, bg: catBg),
                  buildCell(CurrencyFormatter.format(catHistPeriod), catStyle, bg: catBg),
                  buildCell(CurrencyFormatter.format(cat.suggestedBudget), catStyle, bg: catBg),
                  buildCell(CurrencyFormatter.format(catSaving), catStyle, bg: catBg),
                ],
              ));

              for (final sub in cat.subcategories) {
                final subHistPeriod = sub.historicalAvgPerDay * _periodDays;
                final subSaving = subHistPeriod - sub.suggestedBudget;
                final subBg = PdfColor.fromHex('#FFFFFF');
                tableRows.add(pw.TableRow(
                  decoration: pw.BoxDecoration(color: subBg),
                  children: [
                    buildCell('', subStyle, align: pw.Alignment.centerLeft, bg: subBg),
                    buildCell('  › ${sub.subcategoryName}', subStyle,
                        align: pw.Alignment.centerLeft, bg: subBg),
                    buildCell(CurrencyFormatter.format(subHistPeriod), subStyle, bg: subBg),
                    buildCell(CurrencyFormatter.format(sub.suggestedBudget), subStyle, bg: subBg),
                    buildCell(CurrencyFormatter.format(subSaving), subStyle, bg: subBg),
                  ],
                ));
              }
              rowIdx++;
            }

            final totalBg = PdfColor.fromHex('#EDE7F6');
            tableRows.add(pw.TableRow(
              decoration: pw.BoxDecoration(color: totalBg),
              children: [
                buildCell('ΣΥΝΟΛΟ', totalStyle,
                    align: pw.Alignment.centerLeft, bg: totalBg),
                buildCell('', totalStyle, bg: totalBg),
                buildCell(CurrencyFormatter.format(totalHistAvg), totalStyle, bg: totalBg),
                buildCell(CurrencyFormatter.format(totalSuggested), totalStyle, bg: totalBg),
                buildCell(CurrencyFormatter.format(totalSaving), totalStyle, bg: totalBg),
              ],
            ));

            content.add(pw.Table(
              columnWidths: colWidths,
              border: pw.TableBorder.all(
                  color: PdfColor.fromHex('#CCCCCC'), width: 0.4),
              children: tableRows,
            ));

            content.add(pw.SizedBox(height: 8));
            content.add(pw.Text(
              '* Ο υπολογισμός βασίζεται στον ημερήσιο μέσο όρο εξόδων από $_totalHistoricalDays '
                  'ημέρες ιστορικού, κλιμακωμένο στη επιλεγμένη περίοδο με μείωση '
                  '${NumberDisplay.percent(_lastGoalPct, decimals: 0)}.',
              style: pw.TextStyle(font: ttf, fontSize: 7, color: PdfColors.grey600),
            ));

            return content;
          },
        ),
      );

      final bytes = await pdf.save();
      final ts = DateFormat('yyyyMMdd_HHmm').format(now);
      final fileName = 'Στόχος_Εξοικονόμησης_$ts.pdf';

      final savePath = await FilePicker.platform.saveFile(
        dialogTitle: 'Αποθήκευση PDF',
        fileName: fileName,
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        bytes: Uint8List.fromList(bytes),
      );

      if (savePath == null) return;
      if (!mounted) return;

      _showSnack('Το PDF αποθηκεύτηκε επιτυχώς!', isError: false);
    } catch (e) {
      if (!mounted) return;
      _showSnack(
        MessagePolicy.fromError(e, action: 'εξαγωγής PDF'),
        isError: true,
      );
    }
  }
}

// ════════════════════════════════════════════
// HELPER WIDGETS
// ════════════════════════════════════════════

// ── Period Chip ───────────────────────────────
class _PeriodChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color primary;
  final Color textPrimary;
  final bool isDark;

  const _PeriodChip({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.primary,
    required this.textPrimary,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      enabled: true,
      label: '$label${selected ? " (επιλεγμένο)" : ""}',
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? primary : primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? primary : primary.withValues(alpha: 0.3),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected
                  ? ColorsUI.getOnPrimary(context.brightness)
                  : textPrimary,
              fontWeight:
              selected ? FontWeight.bold : FontWeight.normal,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }
}

// ── Date Button ───────────────────────────────
class _DateButton extends StatelessWidget {
  final String label;
  final DateTime? date;
  final VoidCallback onTap;
  final Color primary;
  final Color textPrimary;
  final Color textSecondary;
  final bool isDark;

  const _DateButton({
    required this.label,
    required this.date,
    required this.onTap,
    required this.primary,
    required this.textPrimary,
    required this.textSecondary,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('dd/MM/yyyy');
    return AccessibilityService.semanticButton(
      label: '$label: ${date != null ? fmt.format(date!) : "Μη επιλεγμένο"}',
      onPressed: onTap,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding:
          const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: primary.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: date != null
                  ? primary
                  : primary.withValues(alpha: 0.3),
            ),
          ),
          child: Row(
            children: [
              Icon(Icons.calendar_today_rounded, color: primary, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        style: TextStyle(
                            color: textSecondary, fontSize: 11)),
                    Text(
                      date != null ? fmt.format(date!) : 'Επιλογή...',
                      style: TextStyle(
                        color: date != null ? textPrimary : textSecondary,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Summary Row ───────────────────────────────
class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final Color textPrimary;
  final Color textSecondary;
  final Color? valueColor;
  final bool bold;

  const _SummaryRow({
    required this.label,
    required this.value,
    required this.textPrimary,
    required this.textSecondary,
    this.valueColor,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$label $value',
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(label,
                    style: TextStyle(color: textSecondary, fontSize: 13)),
              ),
              Text(
                value,
                style: TextStyle(
                  color: valueColor ?? textPrimary,
                  fontWeight: bold ? FontWeight.bold : FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Dialog Info Row ───────────────────────────
class _DialogInfoRow extends StatelessWidget {
  final String label;
  final String value;
  final Color textPrimary;
  final Color textSecondary;
  final Color? valueColor;
  final bool bold;

  const _DialogInfoRow({
    required this.label,
    required this.value,
    required this.textPrimary,
    required this.textSecondary,
    this.valueColor,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: TextStyle(
                color: textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: valueColor ?? textPrimary,
                fontSize: 13,
                fontWeight: bold ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Dialog Bullet ─────────────────────────────
class _DialogBullet extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;
  final Color textColor;

  const _DialogBullet({
    required this.icon,
    required this.text,
    required this.color,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: text,
      child: ExcludeSemantics(
        child: Row(
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                style: TextStyle(color: textColor, fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Table Header ──────────────────────────────
class _TableHeader extends StatelessWidget {
  final bool isDark;
  final Color primary;

  const _TableHeader({required this.isDark, required this.primary});

  @override
  Widget build(BuildContext context) {
    // ✅ Στο dark mode το primary είναι ανοιχτό μωβ → χρειάζεται μαύρο κείμενο
    final headerTextColor = ColorsUI.getOnPrimary(
      isDark ? Brightness.dark : Brightness.light,
    );

    return Container(
      decoration: BoxDecoration(
        color: primary,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(10),
          topRight: Radius.circular(10),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          const SizedBox(width: 22),
          Expanded(
            flex: 3,
            child: Text('ΚΑΤΗΓΟΡΙΑ',
                style: TextStyle(
                    color: headerTextColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 11)),
          ),
          Expanded(
            flex: 2,
            child: Text('ΜΕΣΟΣ ΟΡΟΣ',
                textAlign: TextAlign.end,
                style: TextStyle(
                    color: headerTextColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 11)),
          ),
          Expanded(
            flex: 2,
            child: Text('ΑΝΩΤΑΤΟ ΟΡΙΟ',
                textAlign: TextAlign.end,
                style: TextStyle(
                    color: headerTextColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 11)),
          ),
          Expanded(
            flex: 2,
            child: Text('ΕΞΟΙΚΟΝΟΜΗΣΗ',
                textAlign: TextAlign.end,
                style: TextStyle(
                    color: headerTextColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 11)),
          ),
        ],
      ),
    );
  }
}

// ── Category Row ──────────────────────────────
class _CategoryRow extends StatelessWidget {
  final _CategoryBudget cat;
  final bool isExpanded;
  final Color rowBg;
  final Color textPrimary;
  final Color textSecondary;
  final bool isDark;
  final Color primary;
  final Brightness brightness;
  final int periodDays;
  final String Function(double) fmtAmt;
  final VoidCallback onToggle;
  // ✅ ΝΕΟ: σήμανση για uncategorized-only κατηγορίες
  final bool showUncategorizedNote;

  const _CategoryRow({
    required this.cat,
    required this.isExpanded,
    required this.rowBg,
    required this.textPrimary,
    required this.textSecondary,
    required this.isDark,
    required this.primary,
    required this.brightness,
    required this.periodDays,
    required this.fmtAmt,
    required this.onToggle,
    this.showUncategorizedNote = false,
  });

  @override
  Widget build(BuildContext context) {
    final catHistPeriod = cat.historicalAvgPerDay * periodDays;
    final catSaving = catHistPeriod - cat.suggestedBudget;
    final successColor = isDark ? ColorsUI.successDark : ColorsUI.successLight;
    final expenseColor = isDark ? ColorsUI.expenseDark : ColorsUI.expenseLight;
    final hasSubs = cat.subcategories.isNotEmpty;

    return Column(
      children: [
        InkWell(
          onTap: hasSubs ? onToggle : null,
          child: Container(
            color: rowBg,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                if (hasSubs)
                  if (hasSubs)
                    ExcludeSemantics(
                      child: Icon(
                        isExpanded
                            ? Icons.keyboard_arrow_down_rounded
                            : Icons.keyboard_arrow_right_rounded,
                        color: primary, size: 18,
                      ),
                    )
                  else
                    const SizedBox(width: 18),
                const SizedBox(width: 4),
                Expanded(
                  flex: 3,
                  child: Text(
                    cat.categoryName,
                    style: TextStyle(
                      color: textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    fmtAmt(catHistPeriod),
                    textAlign: TextAlign.end,
                    style: TextStyle(color: expenseColor, fontSize: 12),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    fmtAmt(cat.suggestedBudget),
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      color: successColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    fmtAmt(catSaving),
                    textAlign: TextAlign.end,
                    style: TextStyle(color: successColor, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ),

        if (isExpanded && hasSubs)
          ...cat.subcategories.map((sub) {
            final subHistPeriod = sub.historicalAvgPerDay * periodDays;
            final subSaving = subHistPeriod - sub.suggestedBudget;
            return Semantics(
              label: 'Υποκατηγορία ${sub.subcategoryName}',
              child: Container(
                color: primary.withValues(alpha: 0.04),
                padding: const EdgeInsets.only(
                    left: 40, right: 12, top: 8, bottom: 8),
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Row(
                        children: [
                          ExcludeSemantics(
                            child: Icon(Icons.subdirectory_arrow_right_rounded,
                                size: 14, color: textSecondary),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(sub.subcategoryName,
                                style: TextStyle(
                                    color: textSecondary, fontSize: 12)),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        fmtAmt(subHistPeriod),
                        textAlign: TextAlign.end,
                        style: TextStyle(
                            color: expenseColor.withValues(alpha: 0.8),
                            fontSize: 11),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        fmtAmt(sub.suggestedBudget),
                        textAlign: TextAlign.end,
                        style: TextStyle(
                            color: successColor,
                            fontWeight: FontWeight.w600,
                            fontSize: 11),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        fmtAmt(subSaving),
                        textAlign: TextAlign.end,
                        style:
                        TextStyle(color: successColor, fontSize: 11),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),

        // ✅ Σήμανση για κατηγορίες χωρίς αντιστοίχιση υποκατηγοριών
        if (showUncategorizedNote)
          Padding(
            padding: const EdgeInsets.only(left: 36, right: 12, bottom: 6),
            child: Row(
              children: [
                ExcludeSemantics(
                  child: Icon(Icons.info_outline_rounded,
                      size: 13,
                      color: isDark ? ColorsUI.warningDark : ColorsUI.warningLight),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'Τα έξοδα αυτής της κατηγορίας δεν έχουν υποκατηγορία — '
                        'δεν θα εμφανίζεται expandable στον προϋπολογισμό.',
                    style: TextStyle(
                      fontSize: 10,
                      color: isDark ? ColorsUI.warningDark : ColorsUI.warningLight,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ],
            ),
          ),

        Divider(
          height: 1,
          color: ColorsUI.getDivider(brightness),
        ),
      ],
    );
  }
}

// ── Total Row ─────────────────────────────────
class _TotalRow extends StatelessWidget {
  final double totalSuggested;
  final double totalHistAvg;
  final bool isDark;
  final Color primary;
  final Color textPrimary;
  final String Function(double) fmtAmt;

  const _TotalRow({
    required this.totalSuggested,
    required this.totalHistAvg,
    required this.isDark,
    required this.primary,
    required this.textPrimary,
    required this.fmtAmt,
  });

  @override
  Widget build(BuildContext context) {
    final totalSaving = totalHistAvg - totalSuggested;
    final successColor = isDark ? ColorsUI.successDark : ColorsUI.successLight;
    final expenseColor = isDark ? ColorsUI.expenseDark : ColorsUI.expenseLight;

    return Semantics(
      label:
      'Σύνολο: Μέσος Όρος ${fmtAmt(totalHistAvg)}, Ανώτατο Όριο ${fmtAmt(totalSuggested)}, Εξοικονόμηση ${fmtAmt(totalSaving)}',
      child: ExcludeSemantics(
        child: Container(
          decoration: BoxDecoration(
            color: primary.withValues(alpha: 0.15),
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(10),
              bottomRight: Radius.circular(10),
            ),
            border: Border.all(color: primary.withValues(alpha: 0.3)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              const SizedBox(width: 22),
              Expanded(
                flex: 3,
                child: Text('ΣΥΝΟΛΟ',
                    style: TextStyle(
                        color: textPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 13)),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  fmtAmt(totalHistAvg),
                  textAlign: TextAlign.end,
                  style: TextStyle(
                      color: expenseColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 13),
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  fmtAmt(totalSuggested),
                  textAlign: TextAlign.end,
                  style: TextStyle(
                      color: successColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 13),
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  fmtAmt(totalSaving),
                  textAlign: TextAlign.end,
                  style: TextStyle(
                      color: successColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}