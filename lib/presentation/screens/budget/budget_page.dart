// ============================================================
// FILE: budget_page.dart
// Firebase + Providers + Real-time spent via TransactionsProvider
// ΧΩΡΙΣ ScreenUtil (responsive με LayoutBuilder)
// UI/συμπεριφορά ίδια λογική με την αρχική σελίδα
// ============================================================

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'package:family_economy/core/session/session_scope.dart';
import 'package:family_economy/core/utils/debug_config.dart';
import 'package:family_economy/core/utils/period_lease_policy.dart';

import 'package:family_economy/core/utils/icon_mapper.dart';
import 'package:family_economy/core/utils/currency_formatter.dart';
import 'package:family_economy/core/theme/ui_tokens.dart';
import 'package:family_economy/core/accessibility/accessibility_service.dart';
import 'package:family_economy/core/messaging/app_messenger.dart';
import 'package:family_economy/core/utils/write_outcome.dart';
import 'package:family_economy/core/utils/budget_edit_policy.dart';

import 'package:family_economy/models/budget_model.dart';
import 'package:family_economy/providers/accounts_provider.dart';
import 'package:family_economy/providers/budgets_provider.dart';
import 'package:family_economy/providers/categories_provider.dart';
import 'package:family_economy/providers/transactions_provider.dart';

import 'package:family_economy/presentation/screens/budget/input_budget_page.dart';

class BudgetPage extends StatefulWidget {
  const BudgetPage({super.key});

  @override
  State<BudgetPage> createState() => _BudgetPageState();
}

class _BudgetPageState extends State<BudgetPage> with WidgetsBindingObserver {
  Timer? _recalcDebounce;
  static const Duration _recalcDebounceDelay = Duration(milliseconds: 250);

  DateTime? _listeningStart;
  DateTime? _listeningEnd;

  /// E118: lease του 'BUDGETS_PAGE' — κρατά έναν listener όσο ζει η σελίδα.
  PeriodLease? _periodLease;

  DateTime? _lastResumed;

  bool _loadScheduled = false;

  final Set<String> _expandedCategoryKeys = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AccessibilityService.announceAfterFirstFrame(
      context,
      'Σελίδα Προϋπολογισμών. Δείτε και διαχειριστείτε τους προϋπολογισμούς σας.',
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final now = DateTime.now();
      if (_lastResumed != null &&
          now.difference(_lastResumed!) < const Duration(seconds: 2)) {
        return;
      }
      _lastResumed = now;
      DebugConfig.print(
        '📱 BudgetPage: app resumed — invalidating spent fingerprint',
      );
      context.read<BudgetsProvider>().invalidateSpentFingerprint();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _recalcDebounce?.cancel();
    _periodLease?.release();
    super.dispose();
  }

  String _formatDate(String iso) {
    try {
      final date = DateTime.parse(iso);
      return DateFormat('dd/MM').format(date);
    } catch (_) {
      return iso;
    }
  }

  // Ομαδοποίηση budgets ανά σταθερό κλειδί ταυτότητας (E151: όνομα budget
  // + accountId + ημερολογιακό εύρος — όχι εμφανιζόμενα ονόματα/ISO ώρες).
  Map<String, List<_BudgetRowVM>> _groupBudgets(List<_BudgetRowVM> rows) {
    final Map<String, List<_BudgetRowVM>> grouped = {};

    for (final row in rows) {
      final String key = BudgetEditPolicy.groupKey(row.model);
      grouped.putIfAbsent(key, () => []).add(row);
    }

    return grouped;
  }

  // ============================================================
  // MENU ACTIONS
  // ============================================================

  Future<void> _showBudgetMenu(
    BuildContext context,
    List<_BudgetRowVM> groupBudgets,
    BudgetsProvider budgetsProvider,
  ) async {
    final RenderBox button = context.findRenderObject() as RenderBox;
    final RenderBox overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox;

    final RelativeRect position = RelativeRect.fromRect(
      Rect.fromPoints(
        button.localToGlobal(Offset.zero, ancestor: overlay),
        button.localToGlobal(
          button.size.bottomRight(Offset.zero),
          ancestor: overlay,
        ),
      ),
      Offset.zero & overlay.size,
    );

    final brightness = context.brightness;
    final infoColor = ColorsUI.getInfo(brightness);
    final errorColor = ColorsUI.getError(brightness);
    final result = await showMenu<String>(
      context: context,
      position: position,
      items: [
        PopupMenuItem<String>(
          value: 'edit',
          child: Row(
            children: [
              Icon(Icons.edit, size: 20),
              SizedBox(width: 8),
              Text(
                'Επεξεργασία',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'move',
          child: Row(
            children: [
              Icon(Icons.drive_file_move, color: infoColor, size: 20),
              SizedBox(width: 8),
              Text(
                'Μετακίνηση',
                style: TextStyle(color: infoColor, fontSize: 16),
              ),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'delete',
          child: Row(
            children: [
              Icon(Icons.delete, color: errorColor, size: 20),
              SizedBox(width: 8),
              Text(
                'Διαγραφή Προϋπολογισμού',
                style: TextStyle(color: errorColor, fontSize: 16),
              ),
            ],
          ),
        ),
      ],
    );

    if (!mounted) return;

    if (result == 'edit') {
      await _editGroupedBudget(groupBudgets);
    } else if (result == 'move') {
      await _moveGroupedBudget(groupBudgets, budgetsProvider);
    } else if (result == 'delete') {
      await _deleteGroupedBudget(groupBudgets, budgetsProvider);
    }
  }

  Future<void> _editGroupedBudget(List<_BudgetRowVM> groupBudgets) async {
    // ✅ FIX: groupBudgets contains only category-level budgets (subcategory
    // ones are filtered out in visibleBudgets). We need to also include
    // the matching subcategory budgets so InputBudgetPage can pre-fill them.
    final budgetsP = context.read<BudgetsProvider>();

    // Use the first budget's key fields to find ALL budgets in this group
    final firstModel = groupBudgets.first.model;

    final allGroupBudgets = BudgetEditPolicy.groupActionMembers(
      budgets: budgetsP.budgets,
      anchor: firstModel,
    );

    final existing = allGroupBudgets;

    // ✅ Πιάσε τα instances από το ΤΡΕΧΟΝ context
    final accountsP = context.read<AccountsProvider>();
    final categoriesP = context.read<CategoriesProvider>();
    final transactionsP = context.read<TransactionsProvider>();

    final result = await Navigator.push<WriteOutcomeResult>(
      context,
      MaterialPageRoute(
        builder: (_) => MultiProvider(
          providers: [
            ChangeNotifierProvider<AccountsProvider>.value(value: accountsP),
            ChangeNotifierProvider<CategoriesProvider>.value(
              value: categoriesP,
            ),
            ChangeNotifierProvider<BudgetsProvider>.value(value: budgetsP),
            ChangeNotifierProvider<TransactionsProvider>.value(
              value: transactionsP,
            ),
          ],
          child: SessionScope(
            session: context.session,
            child: InputBudgetPage(existingBudgets: existing),
          ),
        ),
      ),
    );

    if (!mounted || result == null) return;
    AppMessenger.showWriteOutcome(
      context,
      result,
      successText: null,
      failureAction: 'αποθήκευσης προϋπολογισμού',
    );
  }

  Future<void> _deleteGroupedBudget(
    List<_BudgetRowVM> groupBudgets,
    BudgetsProvider budgetsProvider,
  ) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final errorColor = ColorsUI.getError(
          Theme.of(dialogContext).brightness,
        );
        return AlertDialog(
          title: const Text('Διαγραφή Προϋπολογισμού'),
          content: Text(
            'Θα διαγραφούν ${groupBudgets.length} κατηγορίες από τον προϋπολογισμό;',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Όχι'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: ElevatedButton.styleFrom(backgroundColor: errorColor),
              child: Text(
                'Ναι',
                style: TextStyle(
                  color: ColorsUI.getAccessibleTextColor(errorColor),
                ),
              ),
            ),
          ],
        );
      },
    );

    if (shouldDelete != true || !mounted) return;

    // ✅ FIX: Βρες ΟΛΑ τα budgets του group (category + subcategory)
    // ώστε να μην μένουν ορφανά subcategory records στο Firestore
    final firstModel = groupBudgets.first.model;
    final allGroupBudgets = BudgetEditPolicy.groupActionMembers(
      budgets: budgetsProvider.budgets,
      anchor: firstModel,
    );

    final uuids = allGroupBudgets.map((e) => e.uuid).toList();

    DebugConfig.print(
      '[DELETE] Διαγραφή ${uuids.length} budgets (category + subcategory)',
    );

    final result = await budgetsProvider.deleteBudgetBatch(uuids);

    if (!mounted) return;
    AppMessenger.showWriteOutcome(
      context,
      result,
      successText: 'Ο προϋπολογισμός διαγράφηκε',
      failureAction: 'διαγραφής προϋπολογισμού',
    );
  }

  Future<void> _moveGroupedBudget(
    List<_BudgetRowVM> groupBudgets,
    BudgetsProvider budgetsProvider,
  ) async {
    final firstBudget = groupBudgets.first;
    DateTime? newStartDate;
    DateTime? newEndDate;

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: context.cSurface,
          title: Semantics(
            header: true,
            child: Text(
              'Μετακίνηση Προϋπολογισμού',
              style: TextStyle(color: context.cText),
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  readOnly: true,
                  child: Text(
                    'Επιλέξτε το νέο χρονικό διάστημα:',
                    style: TextStyle(fontSize: 14, color: context.cText2),
                  ),
                ),
                const SizedBox(height: 16),

                // Current period display
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: context.cSurface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: ColorsUI.getBorder(Theme.of(context).brightness),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Τρέχον Διάστημα:',
                        style: TextStyle(
                          fontSize: 12,
                          color: context.cText2,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Semantics(
                        readOnly: true,
                        label:
                            'Τρέχον διάστημα από ${_formatDate(firstBudget.startDateIso ?? '')} έως ${_formatDate(firstBudget.endDateIso ?? '')}',
                        child: Text(
                          '${_formatDate(firstBudget.startDateIso ?? '')} - ${_formatDate(firstBudget.endDateIso ?? '')}',
                          style: TextStyle(
                            fontSize: 14,
                            color: context.cText,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // New Start Date
                AccessibilityService.semanticMaterialButton(
                  label: 'Επιλογή νέας ημερομηνίας έναρξης',
                  button: OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: DateTime.now(),
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2030),
                        locale: const Locale('el', 'GR'),
                        builder: (context, child) {
                          return Theme(
                            data:
                                Theme.of(context).brightness == Brightness.dark
                                ? ThemeData.dark()
                                : ThemeData.light(),
                            child: child!,
                          );
                        },
                      );
                      if (picked != null) {
                        setDialogState(() => newStartDate = picked);
                      }
                    },
                    icon: const Icon(Icons.calendar_today),
                    label: Text(
                      newStartDate != null
                          ? 'Έναρξη: ${DateFormat('dd/MM/yyyy').format(newStartDate!)}'
                          : 'Επιλέξτε Έναρξη',
                    ),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48),
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // New End Date
                AccessibilityService.semanticMaterialButton(
                  label: 'Επιλογή νέας ημερομηνίας λήξης',
                  button: OutlinedButton.icon(
                    onPressed: newStartDate == null
                        ? null
                        : () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: newStartDate!.add(
                                const Duration(days: 30),
                              ),
                              firstDate: newStartDate!,
                              lastDate: DateTime(2030),
                              locale: const Locale('el', 'GR'),
                              builder: (context, child) {
                                return Theme(
                                  data:
                                      Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? ThemeData.dark()
                                      : ThemeData.light(),
                                  child: child!,
                                );
                              },
                            );
                            if (picked != null) {
                              setDialogState(() => newEndDate = picked);
                            }
                          },
                    icon: const Icon(Icons.calendar_today),
                    label: Text(
                      newEndDate != null
                          ? 'Λήξη: ${DateFormat('dd/MM/yyyy').format(newEndDate!)}'
                          : 'Επιλέξτε Λήξη',
                    ),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48),
                    ),
                  ),
                ),

                if (newStartDate != null && newEndDate != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: ColorsUI.getInfo(
                        context.brightness,
                      ).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: ColorsUI.getInfo(context.brightness),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: ColorsUI.getInfo(context.brightness),
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Θα μετακινηθεί στο διάστημα:\n${DateFormat('dd/MM/yyyy').format(newStartDate!)} - ${DateFormat('dd/MM/yyyy').format(newEndDate!)}',
                            style: TextStyle(
                              fontSize: 12,
                              color: ColorsUI.getInfo(context.brightness),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            AccessibilityService.semanticMaterialButton(
              label: 'Ακύρωση μετακίνησης',
              button: TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: Text('Άκυρο', style: TextStyle(color: context.cText2)),
              ),
            ),
            AccessibilityService.semanticMaterialButton(
              label: 'Επιβεβαίωση μετακίνησης προϋπολογισμού',
              button: ElevatedButton(
                onPressed: newStartDate != null && newEndDate != null
                    ? () => Navigator.pop(dialogContext, true)
                    : null,
                child: const Text('Μετακίνηση'),
              ),
            ),
          ],
        ),
      ),
    );

    if (result != true || newStartDate == null || newEndDate == null) return;

    final firstModel = groupBudgets.first.model;
    final allGroupBudgets = BudgetEditPolicy.groupActionMembers(
      budgets: budgetsProvider.budgets,
      anchor: firstModel,
    );

    final moveResult = await budgetsProvider.updateBudgetDates(
      groupBudgets: allGroupBudgets,
      newStartDate: newStartDate!,
      newEndDate: newEndDate!,
    );

    if (!mounted) return;
    AppMessenger.showWriteOutcome(
      context,
      moveResult,
      successText: 'Ο προϋπολογισμός μετακινήθηκε στο νέο διάστημα',
      failureAction: 'μετακίνησης προϋπολογισμού',
    );
  }

  Future<void> _addNewBudget() async {
    // ✅ Πιάσε τα instances από το ΤΡΕΧΟΝ context (εκεί που υπάρχουν)
    final accountsP = context.read<AccountsProvider>();
    final categoriesP = context.read<CategoriesProvider>();
    final budgetsP = context.read<BudgetsProvider>();
    final transactionsP = context.read<TransactionsProvider>();

    final result = await Navigator.push<WriteOutcomeResult>(
      context,
      MaterialPageRoute(
        builder: (_) => MultiProvider(
          providers: [
            ChangeNotifierProvider<AccountsProvider>.value(value: accountsP),
            ChangeNotifierProvider<CategoriesProvider>.value(
              value: categoriesP,
            ),
            ChangeNotifierProvider<BudgetsProvider>.value(value: budgetsP),
            ChangeNotifierProvider<TransactionsProvider>.value(
              value: transactionsP,
            ),
          ],
          child: SessionScope(
            session: context.session,
            child: const InputBudgetPage(),
          ),
        ),
      ),
    );

    if (!mounted || result == null) return;
    AppMessenger.showWriteOutcome(
      context,
      result,
      successText: null,
      failureAction: 'αποθήκευσης προϋπολογισμού',
    );
  }

  // ============================================================
  // REAL-TIME spent: TransactionsProvider -> recalc visible budgets only
  // ============================================================

  void _ensureTransactionsListenerAndRecalc({
    required TransactionsProvider transactionsP,
    required BudgetsProvider budgetsP,
    required List<BudgetModel> visibleBudgets,
  }) {
    if (visibleBudgets.isEmpty) return;

    // 1) Υπολόγισε minStart / maxEnd από τα visible budgets
    DateTime minStart = visibleBudgets.first.startDate;
    DateTime maxEnd = visibleBudgets.first.endDate;

    for (final b in visibleBudgets) {
      if (b.startDate.isBefore(minStart)) minStart = b.startDate;
      if (b.endDate.isAfter(maxEnd)) maxEnd = b.endDate;
    }

    final rangeChanged =
        _listeningStart == null ||
        _listeningEnd == null ||
        _listeningStart != minStart ||
        _listeningEnd != maxEnd;

    // 2) ✅ ΜΗΝ καλείς loadPeriod μέσα στο build → μετά το frame.
    // Το isPeriodReady ΔΕΝ αποφασίζει φόρτωση (θα δημιουργούσε βρόχο σε
    // permission-denied) — μόνο τον υπολογισμό.
    if (rangeChanged && !_loadScheduled) {
      _loadScheduled = true;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadScheduled = false;
        if (!mounted) return;

        // E101: τα πεδία γράφονται ΕΔΩ, ώστε να περιγράφουν αυτό που
        // πραγματικά φορτώνεται (όχι ένα μεταγενέστερο build).
        _listeningStart = minStart;
        _listeningEnd = maxEnd;

        DebugConfig.print(
          '📅 BudgetPage: loading BUDGETS_PAGE period $minStart → $maxEnd',
        );

        if (_periodLease?.key == 'BUDGETS_PAGE') {
          transactionsP.loadPeriod('BUDGETS_PAGE', minStart, maxEnd);
        } else {
          _periodLease?.release();
          _periodLease = transactionsP.retainPeriod(
            'BUDGETS_PAGE',
            minStart,
            maxEnd,
          );
        }
      });
    }

    // 3) ✅ E101: ένας debounce που ΔΕΝ ακυρώνεται σε κάθε build.
    // Μέσα στο timer διαβάζονται φρέσκα δεδομένα· ο provider αποφασίζει
    // με fingerprint αν χρειάζεται recalc (και κάνει το notifyListeners).
    if (_recalcDebounce != null) return;

    _recalcDebounce = Timer(_recalcDebounceDelay, () {
      _recalcDebounce = null;
      if (!mounted) return;

      final txs = transactionsP.getTransactionsForPeriod('BUDGETS_PAGE');
      final ready = transactionsP.isPeriodReady(
        'BUDGETS_PAGE',
        minStart,
        maxEnd,
      );

      budgetsP.syncSpentFromCache(
        transactions: txs,
        datasetReady: ready,
        rangeKey: '${minStart.toIso8601String()}|${maxEnd.toIso8601String()}',
      );
    });
  }

  /// SEC-007: banner άρνησης εγγραφής — μένει μέχρι να το κλείσει ο χρήστης.
  Widget _buildWriteErrorBanner(
    BuildContext context,
    BudgetsProvider budgetsProvider,
  ) {
    final brightness = Theme.of(context).brightness;
    final errorColor = ColorsUI.getError(brightness);
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        color: errorColor.withValues(alpha: 0.1),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            ExcludeSemantics(
              child: Icon(
                Icons.error_outline_rounded,
                size: 16,
                color: errorColor,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                budgetsProvider.writeError!,
                style: TypographyUI.bodySmall(
                  brightness,
                ).copyWith(color: errorColor),
              ),
            ),
            AccessibilityService.semanticIconButton(
              label: 'Κλείσιμο μηνύματος σφάλματος',
              button: IconButton(
                icon: ExcludeSemantics(
                  child: Icon(Icons.close_rounded, size: 16, color: errorColor),
                ),
                onPressed: budgetsProvider.clearWriteError,
                tooltip: 'Κλείσιμο',
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// E135: παλιοί προϋπολογισμοί `total` — κρυμμένοι από τη λίστα και τις
  /// ενέργειες ομάδας· διαγράφονται μόνο με ρητή επιβεβαίωση του χρήστη.
  Widget _buildLegacyTotalBanner(
    BuildContext context,
    List<BudgetModel> legacyTotals,
  ) {
    final brightness = Theme.of(context).brightness;
    final warningColor = ColorsUI.getWarning(brightness);
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: warningColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: warningColor.withValues(alpha: 0.45)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: Icon(
                Icons.info_outline_rounded,
                size: 20,
                color: warningColor,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Παλιοί προϋπολογισμοί συνόλου: ${legacyTotals.length}',
                    style: TypographyUI.bodyMedium(brightness).copyWith(
                      fontWeight: FontWeight.bold,
                      color: context.cText,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Δεν εμφανίζονται πλέον στη λίστα. Ο καθαρισμός διαγράφει '
                    'μόνο αυτές τις παλιές εγγραφές.',
                    style: TypographyUI.bodySmall(
                      brightness,
                    ).copyWith(color: context.cText2),
                  ),
                  const SizedBox(height: 8),
                  AccessibilityService.semanticMaterialButton(
                    label: 'Καθαρισμός παλιών προϋπολογισμών συνόλου',
                    button: OutlinedButton(
                      onPressed: () =>
                          _confirmCleanupLegacyTotalBudgets(legacyTotals),
                      child: const Text('Καθαρισμός παλιών συνόλων'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmCleanupLegacyTotalBudgets(
    List<BudgetModel> legacyTotals,
  ) async {
    final uuids = legacyTotals.map((b) => b.uuid).toList(growable: false);
    if (uuids.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Καθαρισμός παλιών προϋπολογισμών συνόλου'),
        content: Text(
          uuids.length == 1
              ? 'Θα διαγραφεί 1 παλιός προϋπολογισμός συνόλου. Οι '
                    'προϋπολογισμοί κατηγοριών και υποκατηγοριών δεν αλλάζουν.'
              : 'Θα διαγραφούν ${uuids.length} παλιοί προϋπολογισμοί συνόλου. '
                    'Οι προϋπολογισμοί κατηγοριών και υποκατηγοριών δεν '
                    'αλλάζουν.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Άκυρο'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Διαγραφή'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final budgetsP = context.read<BudgetsProvider>();
    final result = await budgetsP.deleteBudgetBatch(uuids);

    if (!mounted) return;
    AppMessenger.showWriteOutcome(
      context,
      result,
      successText: 'Οι παλιοί προϋπολογισμοί συνόλου διαγράφηκαν',
      failureAction: 'καθαρισμού παλιών συνόλων',
    );
  }

  @override
  Widget build(BuildContext context) {
    // session available if you need it later (δεν το περνάμε στο InputBudgetPage)
    final _ = context.session.userId;

    return Consumer4<
      BudgetsProvider,
      AccountsProvider,
      CategoriesProvider,
      TransactionsProvider
    >(
      builder: (context, budgetsP, accountsP, categoriesP, transactionsP, _) {
        final loading = budgetsP.isLoading;

        final activeBudgets = budgetsP.budgets;
        final legacyTotals = activeBudgets
            .where((b) => b.isTotalBudget)
            .toList(growable: false);
        final visibleBudgets = activeBudgets
            .where((b) => !b.isSubcategoryBudget && !b.isTotalBudget)
            .toList();

        _ensureTransactionsListenerAndRecalc(
          transactionsP: transactionsP,
          budgetsP: budgetsP,
          visibleBudgets: visibleBudgets,
        );

        final rows = <_BudgetRowVM>[];
        for (final b in visibleBudgets) {
          final cat = b.categoryId != null
              ? categoriesP.getCategoryByUuid(b.categoryId!)
              : null;

          final acc = b.accountId != null
              ? accountsP.getAccountByUuid(b.accountId!)
              : null;

          rows.add(
            _BudgetRowVM(
              model: b,
              budgetUuid: b.uuid,
              name: b.name,
              accountName: acc?.name,
              startDateIso: b.startDate.toIso8601String(),
              endDateIso: b.endDate.toIso8601String(),
              categoryName: cat?.name ?? '',
              categoryIcon: cat?.iconIndex,
              amount: b.amount,
              spentAmount: budgetsP.getSpentAmount(b.uuid),
              categoryType: cat?.type ?? 'expense',
              // ✅ NEW
              subcategoryId: b.subcategoryId,
            ),
          );
        }

        final groupedBudgets = _groupBudgets(rows)
          ..removeWhere(
            (key, list) => list.every((b) => b.subcategoryId != null),
          );

        return LayoutBuilder(
          builder: (context, constraints) {
            final content = Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 20),
                  child: loading
                      ? Semantics(
                          label: 'Δεν υπάρχουν αποθηκευμένοι προϋπολογισμοί',
                          excludeSemantics: true,
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                ExcludeSemantics(
                                  child: Icon(
                                    Icons.pie_chart_outline,
                                    size: 80,
                                    color: context.cText2,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  "Δεν υπάρχουν προϋπολογισμοί",
                                  style: TextStyle(
                                    fontSize: 18,
                                    color: context.cText2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.only(bottom: 80),
                          itemCount: groupedBudgets.length,
                          itemBuilder: (context, index) {
                            final key = groupedBudgets.keys.elementAt(index);
                            final group = groupedBudgets[key]!;
                            final firstBudget = group.first;

                            // ✅ NEW: σειρά κατηγοριών όπως είναι στο CategoriesProvider (βάση/φόρτωμα)
                            final order = <String, int>{};
                            final orderedCats = categoriesP.getCategoriesByType(
                              'expense',
                            );
                            for (int i = 0; i < orderedCats.length; i++) {
                              order[orderedCats[i].uuid] = i;
                            }

                            final sortedGroup = [...group]
                              ..sort((a, b) {
                                final oa =
                                    order[a.model.categoryId ?? ''] ?? 999999;
                                final ob =
                                    order[b.model.categoryId ?? ''] ?? 999999;
                                return oa.compareTo(ob);
                              });

                            double totalAmount = 0;
                            double totalSpent = 0;
                            for (final b in group) {
                              totalAmount += b.amount;
                              totalSpent += b.spentAmount;
                            }

                            return Semantics(
                              container: true,
                              label:
                                  'Προϋπολογισμός ${firstBudget.name ?? 'Χωρίς όνομα'}, '
                                  'Λογαριασμός: ${firstBudget.accountName ?? 'Όλοι'}, '
                                  'Περίοδος από ${_formatDate(firstBudget.startDateIso ?? '')} '
                                  'έως ${_formatDate(firstBudget.endDateIso ?? '')}',
                              child: Container(
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 4,
                                ),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: context.cSurface,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: ColorsUI.getBorder(
                                      Theme.of(context).brightness,
                                    ),
                                    width: 1,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: context.cSurface,
                                      blurRadius: 6,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    // Header: Όνομα + Label + Λογαριασμός + Menu
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Row(
                                            children: [
                                              Flexible(
                                                child: ExcludeSemantics(
                                                  child: Text(
                                                    (firstBudget.name ?? '')
                                                                .toString()
                                                                .isNotEmpty ==
                                                            true
                                                        ? firstBudget.name!
                                                        : 'Προϋπολογισμός',
                                                    style: TextStyle(
                                                      fontSize: 15,
                                                      fontWeight: FontWeight.bold,
                                                      color: context.cText,
                                                    ),
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: (firstBudget.accountName !=
                                                        null
                                                    ? ColorsUI.getInfo(
                                                        context.brightness,
                                                      )
                                                    : ColorsUI.getTextSecondary(
                                                        context.brightness,
                                                      ))
                                                .withValues(
                                                  alpha:
                                                      context.brightness ==
                                                          Brightness.dark
                                                      ? 0.22
                                                      : 0.12,
                                                ),
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            border: Border.all(
                                              color: (firstBudget.accountName !=
                                                          null
                                                      ? ColorsUI.getInfo(
                                                          context.brightness,
                                                        )
                                                      : ColorsUI.getTextSecondary(
                                                          context.brightness,
                                                        ))
                                                  .withValues(alpha: 0.45),
                                              width: 1,
                                            ),
                                          ),
                                          child: ExcludeSemantics(
                                            child: Text(
                                              firstBudget.accountName ?? 'Όλοι',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w500,
                                                color:
                                                    firstBudget.accountName !=
                                                        null
                                                    ? ColorsUI.getInfo(
                                                        context.brightness,
                                                      )
                                                    : context.cText2,
                                              ),
                                            ),
                                          ),
                                        ),
                                        Builder(
                                          builder: (buttonContext) {
                                            void openMenu() =>
                                                _showBudgetMenu(
                                                  buttonContext,
                                                  group,
                                                  budgetsP,
                                                );
                                            return AccessibilityService
                                                .semanticButton(
                                                  label:
                                                      'Μενού επιλογών προϋπολογισμού',
                                                  hint:
                                                      'Επεξεργασία ή διαγραφή',
                                                  onPressed: openMenu,
                                                  child: InkWell(
                                                    onTap: openMenu,
                                                    child: Padding(
                                                      padding:
                                                          const EdgeInsets.all(
                                                            4,
                                                          ),
                                                      child: ExcludeSemantics(
                                                        child: Icon(
                                                          Icons.more_vert,
                                                          size: 20,
                                                          color: context.cText2,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                );
                                          },
                                        ),
                                      ],
                                    ),

                                    const SizedBox(height: 8),

                                    // Χρονική διάρκεια
                                    ExcludeSemantics(
                                      child: Text(
                                        '${_formatDate(firstBudget.startDateIso ?? '')} - ${_formatDate(firstBudget.endDateIso ?? '')}',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: context.cText2,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),

                                    const SizedBox(height: 12),

                                    // Κατηγορίες
                                    ...sortedGroup.map((b) {
                                      final brightness = context.brightness;
                                      final successColor = ColorsUI.getSuccess(
                                        brightness,
                                      );
                                      final errorColor = ColorsUI.getError(
                                        brightness,
                                      );
                                      final amount = b.amount;
                                      final spent = b.spentAmount;
                                      final pct = (spent / amount).clamp(0, 1);
                                      final overspent =
                                          CurrencyFormatter.isOverspent(
                                            spent,
                                            amount,
                                          );
                                      final double progress = pct
                                          .clamp(0.0, 1.0)
                                          .toDouble();
                                      final double overspendFactor = overspent
                                          ? ((spent - amount) / amount).clamp(
                                              0.0,
                                              double.infinity,
                                            )
                                          : 0.0;

                                      // ── Βρες υποκατηγορίες αυτής της κατηγορίας στο ίδιο group
                                      final subBudgets = budgetsP.budgets
                                          .where(
                                            (sub) =>
                                                sub.isSubcategoryBudget &&
                                                sub.categoryId ==
                                                    b.model.categoryId &&
                                                sub.name == b.model.name &&
                                                sub.accountId ==
                                                    b.model.accountId &&
                                                sub.startDate.isAtSameMomentAs(
                                                  b.model.startDate,
                                                ) &&
                                                sub.endDate.isAtSameMomentAs(
                                                  b.model.endDate,
                                                ),
                                          )
                                          .toList();

                                      final hasSubcats = subBudgets.isNotEmpty;
                                      final isExpanded = _expandedCategoryKeys
                                          .contains(b.budgetUuid);
                                      void toggleExpanded() {
                                        setState(() {
                                          if (isExpanded) {
                                            _expandedCategoryKeys.remove(
                                              b.budgetUuid,
                                            );
                                          } else {
                                            _expandedCategoryKeys.add(
                                              b.budgetUuid,
                                            );
                                          }
                                        });
                                      }

                                      return Semantics(
                                        container: true,
                                        label:
                                            'Κατηγορία ${b.categoryName}, '
                                            'ποσό ${CurrencyFormatter.format(amount)}, '
                                            'ξοδεύτηκαν ${CurrencyFormatter.format(spent)}',
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            // ── Γραμμή κατηγορίας ──
                                            GestureDetector(
                                              onTap: hasSubcats
                                                  ? toggleExpanded
                                                  : null,
                                              child: Padding(
                                                padding: const EdgeInsets.only(
                                                  bottom: 10,
                                                ),
                                                child: Row(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.center,
                                                  children: [
                                                    // Εικονίδιο κατηγορίας
                                                    ExcludeSemantics(
                                                      child: SizedBox(
                                                        width: 28,
                                                        height: 28,
                                                        child: ClipRRect(
                                                          borderRadius:
                                                              BorderRadius.circular(
                                                                5,
                                                              ),
                                                          child: Image.asset(
                                                            IconMapper.getIconPath(
                                                              'category',
                                                              b.categoryIcon,
                                                              categoryType:
                                                                  b.categoryType ==
                                                                      'income'
                                                                  ? 'income'
                                                                  : 'expense',
                                                            ),
                                                            fit: BoxFit.contain,
                                                            errorBuilder:
                                                                (
                                                                  context,
                                                                  error,
                                                                  stackTrace,
                                                                ) {
                                                                  return Icon(
                                                                    Icons
                                                                        .category,
                                                                    size: 20,
                                                                    color: context
                                                                        .cText2,
                                                                  );
                                                                },
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                    const SizedBox(width: 8),
                                                    // Progress bar + ποσά
                                                    Expanded(
                                                      child: Column(
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .start,
                                                        mainAxisSize:
                                                            MainAxisSize.min,
                                                        children: [
                                                          // Όνομα κατηγορίας + chevron αν έχει subcats
                                                          Row(
                                                            children: [
                                                              Expanded(
                                                                child: ExcludeSemantics(
                                                                  child: Text(
                                                                    b.categoryName ??
                                                                        '',
                                                                    style: TextStyle(
                                                                      fontSize:
                                                                          12,
                                                                      fontWeight:
                                                                          FontWeight
                                                                              .w600,
                                                                      color: context
                                                                          .cText,
                                                                    ),
                                                                    overflow:
                                                                        TextOverflow
                                                                            .ellipsis,
                                                                  ),
                                                                ),
                                                              ),
                                                              if (hasSubcats)
                                                                AccessibilityService
                                                                    .semanticButton(
                                                                      label:
                                                                          isExpanded
                                                                          ? 'Σύμπτυξη υποκατηγοριών για ${b.categoryName}'
                                                                          : 'Ανάπτυξη υποκατηγοριών για ${b.categoryName}',
                                                                      onPressed:
                                                                          toggleExpanded,
                                                                      child: GestureDetector(
                                                                        onTap:
                                                                            toggleExpanded,
                                                                        child: Padding(
                                                                      padding:
                                                                          const EdgeInsets.only(
                                                                            left:
                                                                                4,
                                                                          ),
                                                                      child: ExcludeSemantics(
                                                                        child: Icon(
                                                                          isExpanded
                                                                              ? Icons.expand_less
                                                                              : Icons.expand_more,
                                                                          size:
                                                                              16,
                                                                          color:
                                                                              context.cText2,
                                                                        ),
                                                                      ),
                                                                    ),
                                                                  ),
                                                                ),
                                                            ],
                                                          ),
                                                          const SizedBox(
                                                            height: 3,
                                                          ),
                                                          // Progress bar
                                                          ExcludeSemantics(
                                                            child: Container(
                                                              height: 5,
                                                              decoration: BoxDecoration(
                                                                color: ColorsUI
                                                                    .getBorder(
                                                                      brightness,
                                                                    ),
                                                                borderRadius:
                                                                    BorderRadius.circular(
                                                                      3,
                                                                    ),
                                                              ),
                                                              child: ClipRRect(
                                                                borderRadius:
                                                                    BorderRadius.circular(
                                                                      3,
                                                                    ),
                                                                child: Stack(
                                                                  children: [
                                                                    FractionallySizedBox(
                                                                      widthFactor:
                                                                          progress,
                                                                      child: Container(
                                                                        color:
                                                                            successColor,
                                                                      ),
                                                                    ),
                                                                    if (overspent)
                                                                      FractionallySizedBox(
                                                                        widthFactor:
                                                                            overspendFactor,
                                                                        alignment:
                                                                            Alignment.centerRight,
                                                                        child: Container(
                                                                          color:
                                                                              errorColor,
                                                                        ),
                                                                      ),
                                                                  ],
                                                                ),
                                                              ),
                                                            ),
                                                          ),
                                                          const SizedBox(
                                                            height: 2,
                                                          ),
                                                          // Ξοδεμένο + Ποσοστό
                                                          ExcludeSemantics(
                                                            child: Row(
                                                              mainAxisAlignment:
                                                                  MainAxisAlignment
                                                                      .spaceBetween,
                                                              children: [
                                                                Text(
                                                                  CurrencyFormatter.format(
                                                                    spent,
                                                                  ),
                                                                  style: TextStyle(
                                                                    fontSize: 11,
                                                                    color:
                                                                        overspent
                                                                        ? errorColor
                                                                        : context
                                                                              .cText2,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .w600,
                                                                  ),
                                                                ),
                                                                Text(
                                                                  '${(pct * 100).toStringAsFixed(0)}%',
                                                                  style: TextStyle(
                                                                    fontSize: 11,
                                                                    color:
                                                                        overspent
                                                                        ? errorColor
                                                                        : successColor,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .bold,
                                                                  ),
                                                                ),
                                                              ],
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                    const SizedBox(width: 8),
                                                    // Δεσμευμένο ποσό
                                                    ExcludeSemantics(
                                                      child: Text(
                                                        CurrencyFormatter.format(
                                                          amount,
                                                        ),
                                                        style: TextStyle(
                                                          fontSize: 13,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                          color: context.cText,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),

                                            // ── Υποκατηγορίες (εμφανίζονται μόνο αν expanded) ──
                                            if (hasSubcats && isExpanded) ...[
                                              Padding(
                                                padding: const EdgeInsets.only(
                                                  left: 36,
                                                  bottom: 6,
                                                ),
                                                child: ExcludeSemantics(
                                                  child: Text(
                                                    'Υποκατηγορίες',
                                                    style: TextStyle(
                                                      fontSize: 10,
                                                      fontWeight: FontWeight.w600,
                                                      color: context.cText2,
                                                      letterSpacing: 0.5,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              ...subBudgets.map((sub) {
                                                final subAmount = sub.amount;
                                                final subSpent = budgetsP
                                                    .getSpentAmount(sub.uuid);
                                                final subRemaining =
                                                    subAmount - subSpent;
                                                final subPct = subAmount > 0
                                                    ? (subSpent / subAmount)
                                                          .clamp(0.0, 1.0)
                                                    : 0.0;
                                                final subOverspent =
                                                    CurrencyFormatter.isOverspent(
                                                      subSpent,
                                                      subAmount,
                                                    );

                                                // Βρες το όνομα της υποκατηγορίας
                                                final subcat =
                                                    sub.subcategoryId != null &&
                                                        sub.categoryId != null
                                                    ? categoriesP
                                                          .getSubcategoryByUuid(
                                                            sub.categoryId!,
                                                            sub.subcategoryId!,
                                                          )
                                                    : null;
                                                final subcatName =
                                                    subcat?.name ??
                                                    sub.subcategoryId ??
                                                    '';

                                                return Semantics(
                                                  container: true,
                                                  label:
                                                      'Υποκατηγορία $subcatName, '
                                                      'ποσό ${CurrencyFormatter.format(subAmount)}, '
                                                      'ξοδεύτηκαν ${CurrencyFormatter.format(subSpent)}, '
                                                      '${subOverspent ? 'υπέρβαση ${CurrencyFormatter.format(subRemaining.abs())}' : 'απομένουν ${CurrencyFormatter.format(subRemaining.abs())}'}',
                                                  child: Padding(
                                                    padding:
                                                        const EdgeInsets.only(
                                                          left: 36,
                                                          bottom: 8,
                                                        ),
                                                    child: Row(
                                                      children: [
                                                        // Μικρή γραμμή σύνδεσης
                                                        ExcludeSemantics(
                                                          child: Container(
                                                            width: 2,
                                                            height: 40,
                                                            color:
                                                                ColorsUI.getBorder(
                                                                  brightness,
                                                                ),
                                                            margin:
                                                                const EdgeInsets.only(
                                                                  right: 8,
                                                                ),
                                                          ),
                                                        ),
                                                        Expanded(
                                                          child: Column(
                                                            crossAxisAlignment:
                                                                CrossAxisAlignment
                                                                    .start,
                                                            children: [
                                                              // Όνομα + Ποσό
                                                              Row(
                                                                mainAxisAlignment:
                                                                    MainAxisAlignment
                                                                        .spaceBetween,
                                                                children: [
                                                                  Expanded(
                                                                    child: ExcludeSemantics(
                                                                      child: Text(
                                                                        subcatName,
                                                                        style: TextStyle(
                                                                          fontSize:
                                                                              11,
                                                                          fontWeight:
                                                                              FontWeight.w500,
                                                                          color: context
                                                                              .cText,
                                                                        ),
                                                                        overflow:
                                                                            TextOverflow
                                                                                .ellipsis,
                                                                      ),
                                                                    ),
                                                                  ),
                                                                  ExcludeSemantics(
                                                                    child: Text(
                                                                      CurrencyFormatter.format(
                                                                        subAmount,
                                                                      ),
                                                                      style: TextStyle(
                                                                        fontSize:
                                                                            11,
                                                                        fontWeight:
                                                                            FontWeight
                                                                                .bold,
                                                                        color: context
                                                                            .cText,
                                                                      ),
                                                                    ),
                                                                  ),
                                                                ],
                                                              ),
                                                              const SizedBox(
                                                                height: 3,
                                                              ),
                                                              // Progress bar υποκατηγορίας
                                                              ExcludeSemantics(
                                                                child: Container(
                                                                  height: 3,
                                                                  decoration: BoxDecoration(
                                                                    color: ColorsUI
                                                                        .getBorder(
                                                                          brightness,
                                                                        ),
                                                                    borderRadius:
                                                                        BorderRadius.circular(
                                                                          2,
                                                                        ),
                                                                  ),
                                                                  child: ClipRRect(
                                                                    borderRadius:
                                                                        BorderRadius.circular(
                                                                          2,
                                                                        ),
                                                                    child: FractionallySizedBox(
                                                                      widthFactor:
                                                                          subPct,
                                                                      alignment:
                                                                          Alignment
                                                                              .centerLeft,
                                                                      child: Container(
                                                                        color:
                                                                            subOverspent
                                                                            ? errorColor
                                                                            : successColor,
                                                                      ),
                                                                    ),
                                                                  ),
                                                                ),
                                                              ),
                                                              const SizedBox(
                                                                height: 3,
                                                              ),
                                                              // Απομένουν + %
                                                              ExcludeSemantics(
                                                                child: Row(
                                                                  mainAxisAlignment:
                                                                      MainAxisAlignment
                                                                          .spaceBetween,
                                                                  children: [
                                                                    Text(
                                                                      subOverspent
                                                                          ? 'Υπέρβαση ${CurrencyFormatter.format(subRemaining.abs())}'
                                                                          : 'Απομένουν ${CurrencyFormatter.format(subRemaining.abs())}',
                                                                      style: TextStyle(
                                                                        fontSize:
                                                                            10,
                                                                        color:
                                                                            subOverspent
                                                                            ? errorColor
                                                                            : context.cText2,
                                                                      ),
                                                                    ),
                                                                    Text(
                                                                      '${(subPct * 100).toStringAsFixed(0)}%',
                                                                      style: TextStyle(
                                                                        fontSize:
                                                                            10,
                                                                        fontWeight:
                                                                            FontWeight
                                                                                .bold,
                                                                        color:
                                                                            subOverspent
                                                                            ? errorColor
                                                                            : successColor,
                                                                      ),
                                                                    ),
                                                                  ],
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                );
                                              }),
                                              const SizedBox(height: 4),
                                            ],
                                          ],
                                        ),
                                      );
                                    }),

                                    // Διαχωριστική γραμμή
                                    Divider(
                                      color: ColorsUI.getDivider(
                                        context.brightness,
                                      ),
                                      thickness: 1,
                                      height: 16,
                                    ),

                                    // Τελευταία σειρά: Πορεία + Σύνολο
                                    Semantics(
                                      container: true,
                                      liveRegion: true,
                                      label:
                                          'Πορεία: ${CurrencyFormatter.format(totalSpent)}, '
                                          'Σύνολο: ${CurrencyFormatter.format(totalAmount)}',
                                      excludeSemantics: true,
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Row(
                                            children: [
                                              Text(
                                                'Πορεία: ',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w500,
                                                  color: context.cText2,
                                                ),
                                              ),
                                              Text(
                                                CurrencyFormatter.format(
                                                  totalSpent,
                                                ),
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.bold,
                                                  color:
                                                      totalSpent <= totalAmount
                                                      ? ColorsUI.getSuccess(
                                                          context.brightness,
                                                        )
                                                      : ColorsUI.getError(
                                                          context.brightness,
                                                        ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          Row(
                                            children: [
                                              Text(
                                                'Σύνολο: ',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w500,
                                                  color: context.cText2,
                                                ),
                                              ),
                                              Text(
                                                CurrencyFormatter.format(
                                                  totalAmount,
                                                ),
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.bold,
                                                  color: ColorsUI.getInfo(
                                                    context.brightness,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
                Positioned(
                  right: 20,
                  bottom: 5,
                  child: FloatingActionButton(
                    backgroundColor: context.cPrimary,
                    onPressed: _addNewBudget,
                    tooltip: 'Προσθήκη νέου προϋπολογισμού',
                    child: ExcludeSemantics(
                      child: Icon(
                        Icons.add,
                        size: 32,
                        color: context.cOnPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            );
            return Column(
              children: [
                if (budgetsP.writeError != null)
                  _buildWriteErrorBanner(context, budgetsP),
                if (legacyTotals.isNotEmpty)
                  _buildLegacyTotalBanner(context, legacyTotals),
                Expanded(child: content),
              ],
            );
          },
        );
      },
    );
  }
}

// ============================================================
// VM (για να κρατήσουμε την ίδια λογική UI με grouped "rows")
// ============================================================

class _BudgetRowVM {
  final BudgetModel model;
  final String budgetUuid;

  final String? name;
  final String? accountName;

  final String? startDateIso;
  final String? endDateIso;

  final String? categoryName;
  final int? categoryIcon;

  final double amount;
  final double spentAmount;

  final String categoryType; // ✅ NEW: 'income' ή 'expense'

  // κρατιέται για το removeWhere φίλτρο (ίδια λογική με πριν)
  final String? subcategoryId;

  _BudgetRowVM({
    required this.model,
    required this.budgetUuid,
    required this.name,
    required this.accountName,
    required this.startDateIso,
    required this.endDateIso,
    required this.categoryName,
    required this.categoryIcon,
    required this.amount,
    required this.spentAmount,
    required this.categoryType,
    required this.subcategoryId,
  });
}
