import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';

import 'package:family_economy/core/utils/amount_parser.dart';
import 'package:family_economy/core/utils/icon_mapper.dart';
import 'package:family_economy/core/utils/currency_formatter.dart';
import 'package:family_economy/core/theme/ui_tokens.dart';
import 'package:family_economy/core/utils/debug_config.dart';
import 'package:family_economy/core/widgets/custom_text_field.dart';
import 'package:family_economy/core/widgets/custom_currency_field.dart';
import 'package:family_economy/core/accessibility/accessibility_service.dart';
import 'package:family_economy/core/messaging/app_messenger.dart';
import 'package:family_economy/core/utils/message_policy.dart';
import 'package:family_economy/core/utils/movement_sum_policy.dart';
import 'package:family_economy/core/utils/period_lease_policy.dart';
import 'package:family_economy/core/utils/budget_edit_policy.dart';
import 'package:family_economy/core/utils/calendar_date_policy.dart';
import 'package:family_economy/core/utils/write_outcome.dart';

import 'package:family_economy/models/budget_model.dart';
import 'package:family_economy/providers/accounts_provider.dart';
import 'package:family_economy/providers/categories_provider.dart';
import 'package:family_economy/providers/budgets_provider.dart';
import 'package:family_economy/providers/transactions_provider.dart';
import 'package:family_economy/core/session/session_scope.dart';

class InputBudgetPage extends StatefulWidget {
  /// ✅ EDIT mode: περνάς όλα τα budgets ενός group
  final List<BudgetModel>? existingBudgets;

  const InputBudgetPage({super.key, this.existingBudgets});

  @override
  State<InputBudgetPage> createState() => _InputBudgetPageState();
}

class _InputBudgetPageState extends State<InputBudgetPage> {
  // ============================================================
  // STATE
  // ============================================================

  final TextEditingController _nameController = TextEditingController();

  bool _isUpdatingFromSubcategory = false;

  String? _selectedAccountId; // null = όλοι
  String _periodTypeUi = 'Μήνας';
  DateTime? _startDate;
  DateTime? _endDate;

  bool _isLoading = true;
  bool _isSubmitting = false;

  /// E106: η αρχικοποίηση τρέχει μία φορά, μετά το `CategoriesProvider.firstLoad`.
  bool _initScheduled = false;

  /// E106: ποσά από τις υπάρχουσες εγγραφές — μένουν διαθέσιμα για
  /// κατηγορίες/υποκατηγορίες που φτάνουν αργότερα.
  BudgetEditPrefill? _prefill;

  /// ✅ κρατάμε τη λογική “μόνο εισοδήματα” όπως στο παλιό (επηρεάζει τα έσοδα περιόδου)
  bool _onlyIncome = true;

  /// null = δεν έχει επιλέξει ακόμα, -1 = όλες, αλλιώς categoryId
  String? _selectedCategoryFilter;

  /// Controllers / amounts (uuid keys)
  final Map<String, TextEditingController> _amountControllers = {};
  final Map<String, double> _categoryAmounts = {};

  final Set<String> _expandedCategories = {};

  final Map<String, double> _subcategoryAmounts = {};
  final Map<String, TextEditingController> _subAmountControllers = {};

  final Map<String, bool> _categoryManual = {};

  /// AUD-036: σφάλματα μορφής ανά πεδίο (εμφανίζονται μετά την αποθήκευση).
  final Map<String, String> _amountErrors = {};

  /// Keys για scroll στο πρώτο μη έγκυρο πεδίο.
  final Map<String, GlobalKey> _categoryKeys = {};

  String? _errorMessage;

  // ✅ NEW: debounce για να μην γίνεται setState συνέχεια
  Timer? _limitDebounce;
  static const Duration _limitDebounceDelay = Duration(milliseconds: 120);

  // ✅ NEW: schedule loadPeriod μετά το frame
  bool _txLoadScheduled = false;
  DateTime? _listeningStart;
  DateTime? _listeningEnd;

  /// E118: lease του 'INPUT_BUDGET_PAGE' — κρατά έναν listener όσο ζει η σελίδα.
  PeriodLease? _periodLease;

  // ✅ NEW: για να κάνουμε refresh “Έσοδα περιόδου” μόνο όταν αλλάξει το snapshot
  int _lastTxCount = -1;

  // E142: τα χρώματα του γραφήματος δίνονται theme-aware από το ColorsUI.

  // ============================================================
  // INIT
  // ============================================================

  @override
  void initState() {
    super.initState();
    _initializeDatesAndEditMode();
    _scheduleInitialization();
    AccessibilityService.announceAfterFirstFrame(
      context,
      widget.existingBudgets != null
          ? 'Επεξεργασία προϋπολογισμού. Τροποποιήστε τα στοιχεία και πατήστε Αποθήκευση.'
          : 'Νέος προϋπολογισμός. Συμπληρώστε τα στοιχεία και πατήστε Αποθήκευση.',
    );
  }

  void _initializeDatesAndEditMode() {
    final now = DateTime.now();
    _startDate = DateTime(now.year, now.month, 1);
    _endDate = DateTime(now.year, now.month + 1, 0);

    // EDIT MODE: διάβασε από το πρώτο budget
    if (widget.existingBudgets != null && widget.existingBudgets!.isNotEmpty) {
      final first = widget.existingBudgets!.first;
      _nameController.text = first.name ?? '';
      _selectedAccountId = first.accountId;
      _startDate = first.startDate;
      _endDate = first.endDate;

      // period type mapping
      _periodTypeUi = _mapPeriodTypeToUi(first.periodType);

      // Προαιρετικό: αν θες να “θυμάται” το onlyIncome, χρειάζεται field στο model.
      // Εδώ κρατάμε default true, όπως είπες να μην πειράζουμε μοντέλα.
      _onlyIncome = true;

      // E106: στο edit mode η φόρμα δείχνει αμέσως όλες τις κατηγορίες.
      _selectedCategoryFilter = '-1';
    }
  }

  // ============================================================
  // HELPERS
  // ============================================================

  /// E106: μία αρχικοποίηση, μόλις ολοκληρωθεί το `firstLoad` των κατηγοριών.
  void _scheduleInitialization() {
    if (_initScheduled) return;
    _initScheduled = true;

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;

      final categoriesP = context.read<CategoriesProvider>();
      await categoriesP.firstLoad;
      if (!mounted) return;

      _prepareControllersAndPrefill(categoriesP);
    });
  }

  /// Χτίζει controllers + ποσά από τη νέα policy (χωρίς μηδενισμό ποσών).
  void _prepareControllersAndPrefill(CategoriesProvider categoriesP) {
    final expenseCats = categoriesP.getCategoriesByType('expense');
    final prefill = BudgetEditPolicy.buildPrefill(
      existingBudgets: widget.existingBudgets ?? const <BudgetModel>[],
    );
    _prefill = prefill;

    _categoryAmounts
      ..clear()
      ..addAll(prefill.categoryAmounts);
    _subcategoryAmounts
      ..clear()
      ..addAll(prefill.subcategoryAmounts);
    _categoryManual.clear();
    _expandedCategories.clear();

    final visibleCategoryIds = <String>{};
    final visibleSubcategoryIds = <String>{};

    for (final cat in expenseCats) {
      final catId = cat.uuid;
      visibleCategoryIds.add(catId);

      final subcats = categoriesP.getSubcategoriesForCategory(catId);
      final catAmount = _categoryAmounts[catId] ?? 0.0;

      final catController = _amountControllers.putIfAbsent(
        catId,
        () => TextEditingController(),
      );
      catController.text = catAmount > 0
          ? CurrencyFormatter.formatForInput(catAmount)
          : '';

      _categoryManual[catId] = subcats.isEmpty
          ? true
          : prefill.manualCategories.contains(catId);

      for (final sc in subcats) {
        final subId = sc.uuid;
        visibleSubcategoryIds.add(subId);

        final subAmount = _subcategoryAmounts[subId] ?? 0.0;
        final subController = _subAmountControllers.putIfAbsent(
          subId,
          () => TextEditingController(),
        );
        subController.text = subAmount > 0
            ? CurrencyFormatter.formatForInput(subAmount)
            : '';
      }
    }

    // Ποσά εκτός της τρέχουσας λίστας δεν εμφανίζονται ούτε μετράνε.
    _categoryAmounts.removeWhere(
      (catId, _) => !visibleCategoryIds.contains(catId),
    );
    _subcategoryAmounts.removeWhere(
      (subId, _) => !visibleSubcategoryIds.contains(subId),
    );

    setState(() => _isLoading = false);
  }

  TextEditingController _controllerForCategory(String catId) {
    return _amountControllers.putIfAbsent(catId, () {
      final controller = TextEditingController();
      final amount = _categoryAmounts[catId] ?? 0.0;
      if (amount > 0) {
        controller.text = CurrencyFormatter.formatForInput(amount);
      }
      return controller;
    });
  }

  TextEditingController _controllerForSubcategory(String subId) {
    return _subAmountControllers.putIfAbsent(subId, () {
      final controller = TextEditingController();
      final amount = _subcategoryAmounts[subId] ?? 0.0;
      if (amount > 0) {
        controller.text = CurrencyFormatter.formatForInput(amount);
      }
      return controller;
    });
  }

  GlobalKey _categoryKey(String catId) =>
      _categoryKeys.putIfAbsent(catId, () => GlobalKey());

  /// E106: γεμίζει ποσά για γραμμές που εμφανίστηκαν μετά το init
  /// (π.χ. υποκατηγορίες που ήρθαν αργότερα). Δεν αγγίζει controllers.
  void _seedPrefillAmounts(CategoriesProvider categoriesP) {
    final prefill = _prefill;
    if (prefill == null) return;

    for (final cat in categoriesP.getCategoriesByType('expense')) {
      final catId = cat.uuid;
      final subcats = categoriesP.getSubcategoriesForCategory(catId);

      _categoryAmounts.putIfAbsent(
        catId,
        () => prefill.categoryAmounts[catId] ?? 0.0,
      );
      _categoryManual.putIfAbsent(
        catId,
        () => subcats.isEmpty
            ? true
            : prefill.manualCategories.contains(catId),
      );

      for (final sc in subcats) {
        final subId = sc.uuid;

        // E130: «σπέρνουμε» μόνο γραμμές που δεν υπάρχουν ακόμη.
        // E131: καμία αυτόματη ανάπτυξη — η σελίδα ανοίγει πάντα με όλες
        // τις κατηγορίες συμπτυγμένες και ο χρήστης ανοίγει όποια θέλει.
        if (_subcategoryAmounts.containsKey(subId)) continue;

        _subcategoryAmounts[subId] = prefill.subcategoryAmounts[subId] ?? 0.0;
      }
    }
  }

  String _mapPeriodTypeToUi(String pt) {
    switch (pt) {
      case 'monthly':
        return 'Μήνας';
      case 'weekly':
        return 'Εβδομάδα';
      case 'yearly':
        return 'Έτος';
      default:
        return 'Προσαρμοσμένο';
    }
  }

  String _mapUiToPeriodType(String ui) {
    if (ui == 'Μήνας') return 'monthly';
    if (ui == 'Εβδομάδα') return 'weekly';
    if (ui == 'Έτος') return 'yearly';
    return 'custom';
  }

  String _formatDateLabel(DateTime d) {
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    final yy = d.year.toString();
    return '$dd/$mm/$yy';
  }

  String _periodKey() => 'INPUT_BUDGET_PAGE';

  String _newBudgetDocId(String userId) {
    return FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('budgets')
        .doc()
        .id;
  }

  // ============================================================
  // TRANSACTIONS LISTENER (NO build-time calls)
  // ============================================================

  void _ensureTransactionsListener(TransactionsProvider transactionsP) {
    if (_startDate == null || _endDate == null) return;

    final start = _startDate!;
    final end = _endDate!;

    final rangeChanged =
        _listeningStart == null ||
        _listeningEnd == null ||
        _listeningStart != start ||
        _listeningEnd != end;

    if (rangeChanged && !_txLoadScheduled) {
      _listeningStart = start;
      _listeningEnd = end;
      _txLoadScheduled = true;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        _txLoadScheduled = false;
        if (!mounted) return;

        final periodKey = _periodKey();
        if (_periodLease?.key == periodKey) {
          transactionsP.loadPeriod(periodKey, start, end);
        } else {
          _periodLease?.release();
          _periodLease = transactionsP.retainPeriod(periodKey, start, end);
        }
      });
    }
  }

  double _calculateIncomeForPeriodFromProvider(
    TransactionsProvider transactionsP,
    CategoriesProvider categoriesP,
  ) {
    // SPoT: «μόνο έσοδα» ή καθαρό μη μεταφορών — ίδιος κανόνας παντού.
    final total = MovementSumPolicy.sum(
      transactionsP.getTransactionsForPeriod(_periodKey()),
      MovementSumPolicy.optionsFor(
        _onlyIncome
            ? MovementSurface.inputBudgetOn
            : MovementSurface.inputBudgetOff,
        accountIds: _selectedAccountId == null
            ? const <String>{}
            : <String>{_selectedAccountId!},
      ),
    );

    return total.amount;
  }

  // ============================================================
  // TOTAL LIMIT (DEBOUNCE)
  // ============================================================

  // ============================================================
  // TOTAL LIMIT (DEBOUNCE) — E138: κοινό totalUsed policy
  // ============================================================

  void _checkTotalLimit(double accountIncome) {
    _limitDebounce?.cancel();

    _limitDebounce = Timer(_limitDebounceDelay, () {
      if (!mounted) return;

      final usedCents = BudgetEditPolicy.totalUsedCents(
        categoryAmounts: _categoryAmounts,
      );
      final incomeCents = (accountIncome * 100).round();
      final newMsg = usedCents > incomeCents
          ? 'Υπέρβαση Συνολικού Ποσού Εσόδων Περιόδου'
          : null;

      if (newMsg == _errorMessage) return;

      setState(() {
        _errorMessage = newMsg;
      });
    });
  }

  // ============================================================
  // BUILD PIE CHART
  // ============================================================

  List<PieChartSectionData> _buildPieChartSections(
    double totalIncome,
    Brightness brightness,
  ) {
    final bool isFiltered =
        _selectedCategoryFilter != null && _selectedCategoryFilter != '-1';

    final List<PieChartSectionData> sections = [];
    final chartColors = ColorsUI.getChartColors(brightness);
    final successColor = ColorsUI.getSuccess(brightness);

    // E138: ένας ορισμός used — μόνο ποσά κατηγοριών (το ποσό κατηγορίας
    // περιλαμβάνει ήδη το άθροισμα των υποκατηγοριών της).
    final totalBudget = BudgetEditPolicy.totalUsed(
      categoryAmounts: _categoryAmounts,
      categoryFilter: isFiltered ? _selectedCategoryFilter : null,
    );

    if (totalBudget == 0) {
      sections.add(
        PieChartSectionData(
          value: 1,
          color: successColor,
          title: CurrencyFormatter.format(totalIncome),
          radius: 60,
          titleStyle: TextStyle(
            color: ColorsUI.getAccessibleTextColor(successColor),
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      );
      return sections;
    }

    int idx = 0;
    _categoryAmounts.forEach((catId, amount) {
      if (amount <= 0) return;
      if (isFiltered && catId != _selectedCategoryFilter) return;
      final colorIndex = idx % chartColors.length;
      idx++;
      final sliceColor = chartColors[colorIndex];

      sections.add(
        PieChartSectionData(
          value: amount,
          color: sliceColor,
          title: CurrencyFormatter.format(amount, decimalDigits: 0),
          radius: 70,
          titleStyle: TextStyle(
            color: ColorsUI.getAccessibleTextColor(sliceColor),
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      );
    });

    final remaining = totalIncome - totalBudget;
    if (remaining > 0) {
      sections.add(
        PieChartSectionData(
          value: remaining,
          color: successColor.withValues(alpha: 0.65),
          title: '',
          radius: 60,
        ),
      );
    }

    return sections;
  }

  List<Widget> _buildLegend(
    CategoriesProvider categoriesP,
    BuildContext context,
  ) {
    final bool isFiltered =
        _selectedCategoryFilter != null && _selectedCategoryFilter != '-1';

    final List<Widget> items = [];
    final chartColors = ColorsUI.getChartColors(context.brightness);

    int idx = 0;
    _categoryAmounts.forEach((catId, amount) {
      if (amount <= 0) return;
      if (isFiltered && catId != _selectedCategoryFilter) return;

      final colorIndex = idx % chartColors.length;
      idx++;

      final cat = categoriesP.getCategoryByUuid(catId);
      final name = cat?.name ?? '??';

      items.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: chartColors[colorIndex],
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  name,
                  style: TextStyle(fontSize: 14, color: context.cText),
                ),
              ),
              Text(
                CurrencyFormatter.format(amount),
                style: TextStyle(
                  fontSize: 14,
                  color: chartColors[colorIndex],
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      );
    });

    return items;
  }

  // ============================================================
  // SAVE (BUDGETS PROVIDER) - OFFLINE SAFE
  // ============================================================

  /// AUD-036: ελέγχει **όλα** τα πεδία (και τα κρυφά), ανοίγει την πρώτη
  /// κατηγορία με σφάλμα και κάνει scroll σε αυτή.
  bool _validateAmountFields(CategoriesProvider categoriesP) {
    _amountErrors.clear();
    String? firstCategoryId;
    String? firstMessage;

    void check(String id, String text, String label, String? categoryId) {
      final trimmed = text.trim();
      if (trimmed.isEmpty) return;

      final result = validateAmountInput(trimmed, AmountFieldPolicy.budget);
      if (result is AmountValid) return;

      final message = MessagePolicy.amountError(
        result,
        AmountFieldPolicy.budget,
      );
      _amountErrors[id] = message;
      if (firstMessage == null) {
        firstMessage = '$label: $message';
        firstCategoryId = categoryId;
      }
    }

    for (final cat in categoriesP.getCategoriesByType('expense')) {
      final catController = _amountControllers[cat.uuid];
      if (catController != null) {
        check(cat.uuid, catController.text, '«${cat.name}»', cat.uuid);
      }

      for (final sub in categoriesP.getSubcategoriesForCategory(cat.uuid)) {
        final subController = _subAmountControllers[sub.uuid];
        if (subController != null) {
          check(
            sub.uuid,
            subController.text,
            '«${cat.name} → ${sub.name}»',
            cat.uuid,
          );
        }
      }
    }

    final message = firstMessage;
    if (message == null) {
      setState(() {});
      return true;
    }

    final catId = firstCategoryId;
    setState(() {
      _selectedCategoryFilter = '-1';
      if (catId != null) _expandedCategories.add(catId);
    });

    final key = catId == null ? null : _categoryKeys[catId];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = key?.currentContext;
      if (target == null) return;
      Scrollable.ensureVisible(
        target,
        duration: const Duration(milliseconds: 250),
        alignment: 0.1,
      );
    });

    AppMessenger.error(context, message);
    return false;
  }

  Future<void> _saveBudget({
    required BudgetsProvider budgetsP,
    required CategoriesProvider categoriesP,
  }) async {
    if (_startDate == null || _endDate == null) return;

    if (_isLoading) {
      AppMessenger.error(context, MessagePolicy.budgetNothingToSave);
      return;
    }

    FocusScope.of(context).unfocus();
    if (!_validateAmountFields(categoriesP)) return;

    final categories = <BudgetEditCategoryInput>[
      for (final cat in categoriesP.getCategoriesByType('expense'))
        BudgetEditCategoryInput(
          categoryId: cat.uuid,
          subcategoryIds: [
            for (final sc in categoriesP.getSubcategoriesForCategory(cat.uuid))
              sc.uuid,
          ],
        ),
    ];

    final plan = BudgetEditPolicy.buildPlan(
      categories: categories,
      categoryAmounts: _categoryAmounts,
      subcategoryAmounts: _subcategoryAmounts,
      manualCategories: _categoryManual,
      existingBudgets: widget.existingBudgets ?? const <BudgetModel>[],
    );

    DebugConfig.print(
      '🧮 BUDGET PLAN: ${plan.rows.length} rows, '
      '${plan.deleteUuids.length} deletes '
      '(removed=${plan.removedCount}, blocked=${plan.isBlocked})',
    );

    if (plan.isBlocked) {
      AppMessenger.error(context, MessagePolicy.budgetNothingToSave);
      return;
    }

    if (plan.deleteUuids.isNotEmpty) {
      final confirmed = await _confirmBudgetRemovals(plan.removedCount);
      if (confirmed != true || !mounted) return;
    }

    setState(() => _isSubmitting = true);

    try {
      final userId = context.session.userId;

      final budgetName = _nameController.text.trim();
      final periodType = _mapUiToPeriodType(_periodTypeUi);
      final now = DateTime.now();
      final groupName = budgetName.isEmpty ? null : budgetName;
      final groupIdentity = BudgetEditGroupIdentity(
        name: groupName,
        accountId: _selectedAccountId,
        periodType: periodType,
        startDate: _startDate!,
        endDate: _endDate!,
      );

      final toSave = <BudgetModel>[];
      final createUuids = <String>{};
      for (final row in plan.rows) {
        final existing = row.existing;
        final uuid = row.existingUuid ?? _newBudgetDocId(userId);
        if (existing == null) createUuids.add(uuid);
        // E149: διατήρηση scope στην επεξεργασία. Το scope λογαριασμών ισχύει
        // μόνο όταν ο λογαριασμός της ομάδας δεν άλλαξε ρητά· το scope
        // υποκατηγοριών αφορά μόνο budget κατηγορίας.
        final keepAccountScope =
            existing != null && _selectedAccountId == existing.accountId;
        final includedAccountIds =
            keepAccountScope ? existing.includedAccountIds : null;
        final includedSubcategoryIds = row.subcategoryId == null
            ? existing?.includedSubcategoryIds
            : null;
        toSave.add(
          BudgetModel(
            uuid: uuid,
            userId: userId,
            name: groupName,
            budgetType: row.subcategoryId == null ? 'category' : 'subcategory',
            categoryId: row.categoryId,
            subcategoryId: row.subcategoryId,
            accountId: _selectedAccountId,
            includedAccountIds: includedAccountIds,
            includedSubcategoryIds: includedSubcategoryIds,
            periodType: periodType,
            startDate: _startDate!,
            endDate: _endDate!,
            amount: row.amount,
            currency: 'EUR',
            alertThreshold: 80,
            allowOverspend: true,
            isActive: true,
            createdAt: row.existing?.createdAt ?? now,
            updatedAt: now,
            lastModifiedDeviceId: row.existing?.lastModifiedDeviceId ?? '',
            deleted: false,
          ),
        );
      }

      // E136: τα preserved μέλη (π.χ. total, off-list κατηγορίες/υποκατηγορίες)
      // ακολουθούν τη νέα ταυτότητα ομάδας με ίδιο uuid/ποσό, χωρίς delete.
      toSave.addAll(
        BudgetEditPolicy.carryPreservedToGroup(
          preserved: plan.preserved,
          identity: groupIdentity,
          updatedAt: now,
        ),
      );

      // EDIT MODE: saves + deletes σε ένα batch όταν το σύνολο είναι ≤499
      // (ενιαίο atomic commit)· αλλιώς chunks ≤499 με typed/partial έκβαση.
      final result = await budgetsP.saveBudgetBatch(
        toSave,
        createUuids: createUuids,
        deleteUuids: plan.deleteUuids,
      );

      if (!mounted) return;
      final nonPartialFailure =
          (result.outcome == WriteOutcome.denied ||
              result.outcome == WriteOutcome.failed) &&
          !result.partial;
      if (nonPartialFailure) {
        AppMessenger.showWriteOutcome(
          context,
          result,
          failureAction: 'αποθήκευσης προϋπολογισμού',
        );
        return;
      }
      Navigator.pop(context, result);
    } catch (e) {
      DebugConfig.print('❌ InputBudget save error: $e');
      if (!mounted) return;
      AppMessenger.error(
        context,
        MessagePolicy.fromError(e, action: 'αποθήκευσης προϋπολογισμού'),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<bool?> _confirmBudgetRemovals(int count) {
    final message = count == 1
        ? 'Θα αφαιρεθεί 1 ποσό από τον προϋπολογισμό. Συνέχεια;'
        : 'Θα αφαιρεθούν $count ποσά από τον προϋπολογισμό. Συνέχεια;';

    return showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final errorColor = ColorsUI.getError(
          Theme.of(dialogContext).brightness,
        );
        return AlertDialog(
          title: const Text('Αφαίρεση ποσών'),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Άκυρο'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: ElevatedButton.styleFrom(backgroundColor: errorColor),
              child: Text(
                'Συνέχεια',
                style: TextStyle(
                  color: ColorsUI.getAccessibleTextColor(errorColor),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // ============================================================
  // UI WIDGETS
  // ============================================================

  Widget _buildCard(BuildContext context, Widget child) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    margin: const EdgeInsets.only(bottom: 8),
    decoration: BoxDecoration(
      color: context.cSurface,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(
        color: ColorsUI.getBorder(context.brightness),
        width: 1,
      ),
      boxShadow: [
        BoxShadow(
          color: ColorsUI.byBrightness(
            brightness: context.brightness,
            light: ColorsUI.shadowLight,
            dark: ColorsUI.shadowDark,
          ),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ],
    ),
    child: child,
  );

  Widget _buildDateField(
    BuildContext context,
    String label,
    DateTime? date,
    void Function(DateTime) onSelected,
    VoidCallback onChanged,
  ) {
    Future<void> pickDate() async {
      final d = await showDatePicker(
        context: context,
        initialDate: date ?? DateTime.now(),
        firstDate: DateTime(2020),
        lastDate: DateTime(2030),
      );
      if (d != null) {
        onSelected(d);
        setState(() {});
        onChanged();
      }
    }

    return _buildCard(
      context,
      AccessibilityService.semanticButton(
        label: 'Επιλογή ημερομηνίας $label',
        hint: 'Επιλέξτε ημερομηνία για το πεδίο $label',
        onPressed: pickDate,
        child: InkWell(
          onTap: pickDate,
          child: InputDecorator(
            decoration: const InputDecoration(
              border: InputBorder.none,
            ).copyWith(labelText: label),
            child: Text(date == null ? 'Επιλέξτε' : _formatDateLabel(date)),
          ),
        ),
      ),
    );
  }

  /// ------------------------------------------------------------
  ///  Euro TextField (ίδια λειτουργία καθαρισμού)
  /// ------------------------------------------------------------
  Widget euroInputField({
    required BuildContext context,
    required TextEditingController controller,
    required bool enabled,
    required ValueChanged<AmountParseResult> onResult,
    String? errorText,
  }) {
    return CustomCurrencyField(
      compact: true,
      controller: controller,
      label: 'Ποσό',
      hint: '0,00',
      enabled: enabled,
      policy: AmountFieldPolicy.budget,
      externalErrorText: errorText,
      textInputAction: TextInputAction.done,
      onResult: onResult,
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Consumer4<
      AccountsProvider,
      CategoriesProvider,
      BudgetsProvider,
      TransactionsProvider
    >(
      builder: (context, accountsP, categoriesP, budgetsP, transactionsP, _) {
        // 1) categories/accounts from providers
        // E16/E26: κρατά τον ήδη επιλεγμένο λογαριασμό ακόμη κι αν είναι
        // αρχειοθετημένος, ώστε το dropdown να μην έχει orphan `initialValue`.
        final accounts = accountsP.accounts
            .where(
              (a) => !a.deleted && (a.isActive || a.uuid == _selectedAccountId),
            )
            .toList();
        final expenseCats = categoriesP.getCategoriesByType('expense');

        // 2) E106: η αρχικοποίηση γίνεται μία φορά, μετά το firstLoad
        // (βλ. `_scheduleInitialization`). Μέχρι τότε μένει ο spinner.
        if (_isLoading) {
          return Scaffold(
            body: Semantics(
              liveRegion: true,
              label: 'Φόρτωση προϋπολογισμού. Παρακαλώ περιμένετε.',
              excludeSemantics: true,
              child: const Center(
                child: ExcludeSemantics(child: CircularProgressIndicator()),
              ),
            ),
          );
        }

        // 3) E106: ποσά για γραμμές που εμφανίστηκαν μετά το init.
        _seedPrefillAmounts(categoriesP);

        // 4) Ensure tx listener (NO build-time calls)
        _ensureTransactionsListener(transactionsP);

        // 4) Income (real-time)
        final income = _calculateIncomeForPeriodFromProvider(
          transactionsP,
          categoriesP,
        );

        // 5) Only react when tx snapshot changes (avoid loops)
        final txCount = transactionsP
            .getTransactionsForPeriod(_periodKey())
            .length;
        if (txCount != _lastTxCount) {
          _lastTxCount = txCount;

          // debounce validation, no heavy setState here
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            _checkTotalLimit(income);
          });
        }

        // 6) responsive paddings/width
        return LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final isWide = w >= 900;
            final horizontal = isWide ? 24.0 : 16.0;
            final brightness = context.brightness;
            final saveColor = ColorsUI.getSuccess(brightness);
            final onSaveColor = ColorsUI.getAccessibleTextColor(saveColor);

            final title = widget.existingBudgets != null
                ? 'Επεξεργασία Προϋπολογισμού'
                : 'Νέος Προϋπολογισμός';

            return Scaffold(
              appBar: AppBar(
                backgroundColor: context.cPrimary,
                elevation: 0,
                iconTheme: IconThemeData(color: context.cOnPrimary),
                title: Text(
                  title,
                  style: context.titleMd.withColor(context.cOnPrimary),
                ),
                centerTitle: true,
              ),
              body: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: horizontal,
                  vertical: 24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildCard(
                      context,
                      CustomTextField(
                        controller: _nameController,
                        label: 'Όνομα Προϋπολογισμού (προαιρετικό)',
                        hint: 'Π.χ. “Οικογενειακός Μήνας”',
                        required: false,
                        textInputAction: TextInputAction.next,
                        onChanged: (_) {},
                      ),
                    ),

                    _buildCard(
                      context,
                      Semantics(
                        label: 'Επιλογή περιόδου προϋπολογισμού',
                        child: DropdownButtonFormField<String>(
                          initialValue: _periodTypeUi,
                          decoration: const InputDecoration(
                            labelText: 'Περίοδος',
                            border: InputBorder.none,
                          ),
                          items:
                              const [
                                    'Μήνας',
                                    'Εβδομάδα',
                                    'Έτος',
                                    'Προσαρμοσμένο',
                                  ]
                                  .map(
                                    (s) => DropdownMenuItem(
                                      value: s,
                                      child: Text(s),
                                    ),
                                  )
                                  .toList(),
                          onChanged: (val) async {
                            if (val == null) return;
                            setState(() {
                              _periodTypeUi = val;
                              final now = DateTime.now();

                              if (val == 'Μήνας') {
                                _startDate = DateTime(now.year, now.month, 1);
                                _endDate = DateTime(now.year, now.month + 1, 0);
                              } else if (val == 'Εβδομάδα') {
                                // E141: ημερολογιακή Δευτέρα–Κυριακή, όχι ώρα.
                                _startDate =
                                    CalendarDatePolicy.startOfWeek(now);
                                _endDate = CalendarDatePolicy.endOfWeek(now);
                              } else if (val == 'Έτος') {
                                _startDate = DateTime(now.year, 1, 1);
                                _endDate = DateTime(now.year, 12, 31);
                              }
                            });

                            // refresh tx listener safely
                            _ensureTransactionsListener(transactionsP);
                            _checkTotalLimit(income);
                          },
                        ),
                      ),
                    ),

                    if (_periodTypeUi == 'Προσαρμοσμένο') ...[
                      Row(
                        children: [
                          Expanded(
                            child: _buildDateField(
                              context,
                              'Από',
                              _startDate,
                              (d) => setState(() => _startDate = d),
                              () {
                                _ensureTransactionsListener(transactionsP);
                                _checkTotalLimit(income);
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildDateField(
                              context,
                              'Έως',
                              _endDate,
                              (d) => setState(() => _endDate = d),
                              () {
                                _ensureTransactionsListener(transactionsP);
                                _checkTotalLimit(income);
                              },
                            ),
                          ),
                        ],
                      ),
                    ],

                    _buildCard(
                      context,
                      Semantics(
                        label: 'Επιλογή λογαριασμού για τον προϋπολογισμό',
                        child: DropdownButtonFormField<String?>(
                          initialValue: _selectedAccountId,
                          dropdownColor: context.cSurface,
                          decoration: InputDecoration(
                            labelText: 'Λογαριασμός',
                            labelStyle: TextStyle(color: context.cText2),
                            border: InputBorder.none,
                          ),
                          items: [
                            const DropdownMenuItem<String?>(
                              value: null,
                              child: Text('όλοι οι Λογαριασμοί'),
                            ),
                            ...accounts.map(
                              (a) => DropdownMenuItem<String?>(
                                value: a.uuid,
                                child: Text(a.name),
                              ),
                            ),
                          ],
                          onChanged: (v) {
                            setState(() => _selectedAccountId = v);
                            _checkTotalLimit(income);
                          },
                        ),
                      ),
                    ),

                    _buildCard(
                      context,
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: context.cSurface,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'Έσοδα περιόδου: ${CurrencyFormatter.format(income)}',
                                style: TextStyle(
                                  color: ColorsUI.getSuccess(brightness),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Semantics(
                            label: 'Φίλτρο μόνο εσόδων',
                            hint:
                                'Ενεργοποιήστε για να υπολογίζονται μόνο τα έσοδα της περιόδου',
                            child: Switch(
                              value: _onlyIncome,
                              onChanged: (v) {
                                setState(() => _onlyIncome = v);
                                _checkTotalLimit(income);
                              },
                            ),
                          ),
                        ],
                      ),
                    ),

                    if (income > 0 &&
                        _buildPieChartSections(income, brightness).isNotEmpty)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: context.cSurface,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: ColorsUI.byBrightness(
                                brightness: brightness,
                                light: ColorsUI.shadowLight,
                                dark: ColorsUI.shadowDark,
                              ),
                              blurRadius: 5,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              height: 150,
                              width: 150,
                              child: Semantics(
                                label: 'Διάγραμμα προϋπολογισμού',
                                hint:
                                    'Εμφανίζει την κατανομή των ποσών ανά κατηγορία και το υπόλοιπο ποσό',
                                excludeSemantics: true,
                                child: ExcludeSemantics(
                                  child: PieChart(
                                    PieChartData(
                                      sections: _buildPieChartSections(
                                        income,
                                        brightness,
                                      ),
                                      centerSpaceRadius: 10,
                                      sectionsSpace: 2,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 20),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: _buildLegend(categoriesP, context),
                              ),
                            ),
                          ],
                        ),
                      ),

                    const SizedBox(height: 16),

                    // Filter categories dropdown
                    _buildCard(
                      context,
                      DropdownButtonFormField<String?>(
                        initialValue: _selectedCategoryFilter,
                        dropdownColor: context.cSurface,
                        decoration: InputDecoration(
                          labelText: 'Φίλτρο Κατηγοριών',
                          labelStyle: TextStyle(color: context.cText2),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                        ),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: '-1',
                            child: Text('Όλες οι Κατηγορίες'),
                          ),
                          ...expenseCats.map(
                            (cat) => DropdownMenuItem<String?>(
                              value: cat.uuid,
                              child: Text(cat.name),
                            ),
                          ),
                        ],
                        onChanged: (value) {
                          setState(() => _selectedCategoryFilter = value);
                        },
                      ),
                    ),

                    if (_errorMessage != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 18),
                        child: Semantics(
                          liveRegion: true,
                          label: _errorMessage!,
                          excludeSemantics: true,
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: ColorsUI.getError(brightness),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              _errorMessage!,
                              style: TextStyle(
                                color: ColorsUI.getAccessibleTextColor(
                                  ColorsUI.getError(brightness),
                                ),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),

                    // Categories list (filtered)
                    if (_selectedCategoryFilter != null)
                      ...(((_selectedCategoryFilter == '-1')
                              ? expenseCats
                              : expenseCats.where(
                                  (c) => c.uuid == _selectedCategoryFilter,
                                ))
                          .map((cat) {
                            final catId = cat.uuid;
                            final subcats = categoriesP
                                .getSubcategoriesForCategory(catId);
                            final hasSubcats = subcats.isNotEmpty;
                            final isExpanded = _expandedCategories.contains(
                              catId,
                            );

                            final subTotal = subcats.fold<double>(
                              0.0,
                              (total, s) =>
                                  total + (_subcategoryAmounts[s.uuid] ?? 0.0),
                            );

                            return Container(
                              key: _categoryKey(catId),
                              margin: const EdgeInsets.only(bottom: 16),
                              decoration: BoxDecoration(
                                color: context.cSurface,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                    color: ColorsUI.byBrightness(
                                      brightness: brightness,
                                      light: ColorsUI.shadowLight,
                                      dark: ColorsUI.shadowDark,
                                    ),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Column(
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 12,
                                    ),
                                    child: Semantics(
                                      label: 'Κατηγορία ${cat.name}',
                                      child: Row(
                                        children: [
                                          ExcludeSemantics(
                                            child: Image.asset(
                                              IconMapper.getIconPath(
                                                'category',
                                                cat.iconIndex,
                                                categoryType: 'expense',
                                              ),
                                              width: 36,
                                              height: 36,
                                              errorBuilder: (_, _, _) => Icon(
                                                Icons.category,
                                                color: context.cText,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 16),
                                          Expanded(
                                            child: Text(
                                              cat.name,
                                              style: const TextStyle(
                                                fontSize: 16,
                                              ),
                                            ),
                                          ),
                                          if (hasSubcats)
                                            IconButton(
                                              tooltip: isExpanded
                                                  ? 'Σύμπτυξη υποκατηγοριών για ${cat.name}'
                                                  : 'Ανάπτυξη υποκατηγοριών για ${cat.name}',
                                              icon: ExcludeSemantics(
                                                child: Icon(
                                                  isExpanded
                                                      ? Icons.expand_less
                                                      : Icons.expand_more,
                                                  color: context.cText2,
                                                ),
                                              ),
                                              onPressed: () {
                                                setState(() {
                                                  if (isExpanded) {
                                                    _expandedCategories.remove(
                                                      catId,
                                                    );
                                                  } else {
                                                    _expandedCategories.add(
                                                      catId,
                                                    );
                                                  }
                                                });
                                              },
                                            ),
                                          SizedBox(
                                            width: 110,
                                            child: euroInputField(
                                              context: context,
                                              controller:
                                                  _controllerForCategory(
                                                    catId,
                                                  ),
                                              enabled:
                                                  !hasSubcats ||
                                                  subTotal == 0.0,
                                              errorText: _amountErrors[catId],
                                              onResult: (result) {
                                                if (_isUpdatingFromSubcategory) {
                                                  return;
                                                }

                                                if (result is AmountInvalid) {
                                                  setState(() {});
                                                  _checkTotalLimit(income);
                                                  return;
                                                }

                                                _amountErrors.remove(catId);
                                                final v =
                                                    result.valueOrNull ?? 0.0;
                                                _categoryAmounts[catId] = v;

                                                if (v > 0) {
                                                  _categoryManual[catId] = true;
                                                  for (final sc in subcats) {
                                                    _subcategoryAmounts[sc
                                                            .uuid] =
                                                        0.0;
                                                    _amountErrors.remove(
                                                      sc.uuid,
                                                    );
                                                    _subAmountControllers[sc
                                                                .uuid]
                                                            ?.text =
                                                        '';
                                                  }
                                                } else {
                                                  _categoryManual[catId] =
                                                      false;
                                                }

                                                setState(() {});
                                                _checkTotalLimit(income);
                                              },
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),

                                  if (isExpanded && hasSubcats)
                                    ...subcats.map((sub) {
                                      final subId = sub.uuid;

                                      return Container(
                                        margin: const EdgeInsets.fromLTRB(
                                          56,
                                          4,
                                          16,
                                          4,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 8,
                                        ),
                                        decoration: BoxDecoration(
                                          border: Border(
                                            left: BorderSide(
                                              color: ColorsUI.getBorder(
                                                brightness,
                                              ),
                                              width: 2,
                                            ),
                                          ),
                                        ),
                                        child: Semantics(
                                          label: 'Υποκατηγορία ${sub.name}',
                                          child: Row(
                                            children: [
                                              ExcludeSemantics(
                                                child: Image.asset(
                                                  IconMapper.getIconPath(
                                                    'subcategory',
                                                    sub.iconIndex,
                                                    categoryType: 'expense',
                                                  ),
                                                  width: 28,
                                                  height: 28,
                                                  errorBuilder: (_, _, _) =>
                                                      Icon(
                                                        Icons.label,
                                                        color: context.cText,
                                                      ),
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Text(
                                                  sub.name,
                                                  style: const TextStyle(
                                                    fontSize: 15,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              SizedBox(
                                                width: 100,
                                                child: euroInputField(
                                                  context: context,
                                                  controller:
                                                      _controllerForSubcategory(
                                                        subId,
                                                      ),
                                                  enabled:
                                                      !(_categoryManual[catId] ??
                                                          false),
                                                  errorText:
                                                      _amountErrors[subId],
                                                  onResult: (result) {
                                                    if (result
                                                        is AmountInvalid) {
                                                      setState(() {});
                                                      _checkTotalLimit(
                                                        income,
                                                      );
                                                      return;
                                                    }

                                                    _amountErrors.remove(subId);
                                                    final v =
                                                        result.valueOrNull ??
                                                        0.0;
                                                    _subcategoryAmounts[subId] =
                                                        v;

                                                    _categoryManual[catId] =
                                                        false;

                                                    double sum = 0.0;
                                                    for (final sc in subcats) {
                                                      sum +=
                                                          _subcategoryAmounts[sc
                                                              .uuid] ??
                                                          0.0;
                                                    }

                                                    _categoryAmounts[catId] =
                                                        sum;
                                                    _amountErrors.remove(catId);

                                                    _isUpdatingFromSubcategory =
                                                        true;
                                                    _amountControllers[catId]
                                                        ?.text = sum > 0
                                                        ? CurrencyFormatter
                                                              .formatForInput(
                                                                sum,
                                                              )
                                                        : '';
                                                    _isUpdatingFromSubcategory =
                                                        false;

                                                    setState(() {});
                                                    _checkTotalLimit(income);
                                                  },
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    }),

                                  if (isExpanded && subTotal > 0)
                                    Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: Text(
                                        'Άθροισμα υποκατηγοριών: ${CurrencyFormatter.format(subTotal)}',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                          color: ColorsUI.getInfo(brightness),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            );
                          })),

                    const SizedBox(height: 40),

                    Row(
                      children: [
                        Expanded(
                          child: AccessibilityService.semanticMaterialButton(
                            label: 'Ακύρωση',
                            hint:
                                'Επιστρέφει χωρίς αποθήκευση του προϋπολογισμού',
                            button: ElevatedButton(
                              onPressed: () => Navigator.pop(context),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Theme.of(
                                  context,
                                ).colorScheme.secondaryContainer,
                                foregroundColor: Theme.of(
                                  context,
                                ).colorScheme.onSecondaryContainer,
                              ),
                              child: const Text('Άκυρο'),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: AccessibilityService.semanticMaterialButton(
                            label: 'Αποθήκευση προϋπολογισμού',
                            hint:
                                'Αποθηκεύει τον προϋπολογισμό και επιστρέφει στην προηγούμενη οθόνη',
                            button: ElevatedButton(
                              onPressed: _isSubmitting
                                  ? null
                                  : () => _saveBudget(
                                      budgetsP: budgetsP,
                                      categoriesP: categoriesP,
                                    ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: saveColor,
                                foregroundColor: onSaveColor,
                              ),
                              child: _isSubmitting
                                  ? Semantics(
                                      liveRegion: true,
                                      label:
                                          'Αποθήκευση σε εξέλιξη. Παρακαλώ περιμένετε.',
                                      excludeSemantics: true,
                                      child: SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: ExcludeSemantics(
                                          child: CircularProgressIndicator(
                                            color: onSaveColor,
                                            strokeWidth: 2,
                                          ),
                                        ),
                                      ),
                                    )
                                  : const Text('Αποθήκευση'),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 30),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    _limitDebounce?.cancel();

    _nameController.dispose();
    for (final c in _amountControllers.values) {
      c.dispose();
    }
    for (final c in _subAmountControllers.values) {
      c.dispose();
    }

    _periodLease?.release();

    super.dispose();
  }
}
