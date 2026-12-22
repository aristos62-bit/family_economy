// ============================================================
// FILE: graf_6_page.dart
// PURPOSE: Detailed Transactions List View with Filtering (Realtime + Offline-safe)
// Location: lib/presentation/screens/charts/graf_6_page.dart
// ============================================================

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:family_economy/providers/accounts_provider.dart';
import 'package:family_economy/providers/categories_provider.dart';
import 'package:family_economy/providers/transactions_provider.dart';
import 'package:family_economy/core/utils/chart_helpers.dart';
import 'package:family_economy/core/utils/movement_sum_policy.dart';
import 'package:family_economy/core/utils/period_lease_policy.dart';
import 'package:family_economy/core/utils/transaction_reference_policy.dart';
import 'package:family_economy/core/theme/ui_tokens.dart';
import 'package:family_economy/core/accessibility/accessibility_service.dart';

class Graf6Page extends StatefulWidget {
  final String selectedPeriod;

  const Graf6Page({super.key, required this.selectedPeriod});

  @override
  State<Graf6Page> createState() => _Graf6PageState();
}

class _Graf6PageState extends State<Graf6Page> {
  static const int _maxRows = 100;

  String _filterType = 'all'; // all, income, expense, transfer

  /// E118: lease της περιόδου — ο listener κλείνει με το release.
  PeriodLease? _periodLease;

  // Για να μη “φωνάζει” ο screen reader σε κάθε rebuild
  int? _lastAnnouncedCount;
  bool _lastAnnouncedError = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadPeriod();
    });
  }

  @override
  void didUpdateWidget(covariant Graf6Page oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedPeriod != widget.selectedPeriod) {
      _loadPeriod();
    }
  }

  @override
  void dispose() {
    _periodLease?.release();
    super.dispose();
  }

  String get _periodKey => widget.selectedPeriod;

  // ----------------------------
  // PERIOD (Realtime, Offline-safe — ίδιος provider με τα άλλα γραφήματα)
  // ----------------------------
  Future<void> _loadPeriod() async {
    if (!mounted) return;

    final transactionsProvider = context.read<TransactionsProvider>();
    final dateRange = ChartHelpers.getDateRange(widget.selectedPeriod);
    final startDate = DateTime.parse(dateRange['start']!);
    final endDate = DateTime.parse(dateRange['end']!);

    if (_periodLease?.key == _periodKey) {
      await transactionsProvider.loadPeriod(
        _periodKey,
        startDate,
        endDate,
      );
    } else {
      _periodLease?.release();
      _periodLease = transactionsProvider.retainPeriod(
        _periodKey,
        startDate,
        endDate,
      );
    }
  }

  // ----------------------------
  // MOVEMENTS -> UI MODEL (SPoT)
  // ----------------------------
  MovementKind? get _kindFilter {
    switch (_filterType) {
      case 'income':
        return MovementKind.income;
      case 'expense':
        return MovementKind.expense;
      case 'transfer':
        return MovementKind.transfer;
      default:
        return null;
    }
  }

  List<TransactionModel> _filteredMovements(
    List<TransactionModel> transactions,
  ) {
    return MovementSumPolicy.filter(
      transactions,
      MovementSumPolicy.optionsFor(
        MovementSurface.graf6List,
        now: DateTime.now(),
        kind: _kindFilter,
      ),
    );
  }

  List<Map<String, dynamic>> _buildEntries({
    required List<TransactionModel> shownMovements,
    required AccountsProvider accountsProvider,
    required CategoriesProvider categoriesProvider,
  }) {
    return [
      for (final t in shownMovements)
        _mapTransaction(t, accountsProvider, categoriesProvider),
    ];
  }

  Map<String, dynamic> _mapTransaction(
    TransactionModel t,
    AccountsProvider accountsProvider,
    CategoriesProvider categoriesProvider,
  ) {
    final kind = MovementSumPolicy.kindOf(t);
    final type = kind.name;

    final account = accountsProvider.getAccountByUuid(t.accountId);
    final categoryId = t.categoryId;
    final hasCategory = categoryId != null && categoryId.trim().isNotEmpty;
    final category =
        hasCategory ? categoriesProvider.getCategoryByUuid(categoryId) : null;
    final subcategory = (hasCategory && t.subcategoryId != null)
        ? categoriesProvider.getSubcategoryByUuid(categoryId, t.subcategoryId!)
        : null;

    // AUD-060: κίνηση χωρίς κατηγορία ≠ κίνηση σε διαγραμμένη κατηγορία.
    final categoryName = kind == MovementKind.transfer
        ? 'Μεταφορά'
        : !hasCategory
            ? 'Χωρίς κατηγορία'
            : (category?.name ??
                TransactionReferencePolicy.orphanCategoryLabel);

    return {
      'id': t.id,
      'type': type,
      'amount': t.amount,
      'date': t.date,
      'account_name': account?.name ?? 'Άγνωστος',
      'category_name': categoryName,
      'subcategory_name':
          kind == MovementKind.transfer ? null : subcategory?.name,
      'notes': t.notes,
    };
  }

  // ----------------------------
  // ACCESSIBILITY ANNOUNCEMENTS (safe)
  // ----------------------------
  void _announceCountIfChanged(int count) {
    if (!mounted) return;
    if (_lastAnnouncedCount == count && !_lastAnnouncedError) return;

    _lastAnnouncedError = false;
    _lastAnnouncedCount = count;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (count == 0) {
        AccessibilityService.announcePolite('Δεν βρέθηκαν κινήσεις');
      } else {
        AccessibilityService.announcePolite('Βρέθηκαν $count κινήσεις');
      }
    });
  }

  void _announceErrorOnce() {
    if (!mounted) return;
    if (_lastAnnouncedError) return;

    _lastAnnouncedError = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      AccessibilityService.announceError('Σφάλμα φόρτωσης κινήσεων');
    });
  }

  // ----------------------------
  // FILTER
  // ----------------------------
  void _onFilterChanged(String newFilter) {
    setState(() => _filterType = newFilter);

    String filterLabel;
    switch (newFilter) {
      case 'all':
        filterLabel = 'όλες';
        break;
      case 'income':
        filterLabel = 'έσοδα';
        break;
      case 'expense':
        filterLabel = 'έξοδα';
        break;
      case 'transfer':
        filterLabel = 'μεταφορές';
        break;
      default:
        filterLabel = newFilter;
    }

    AccessibilityService.announcePolite('Φίλτρο άλλαξε σε $filterLabel');

    // Reset announce state ώστε να ανακοινώσει σωστά το νέο αποτέλεσμα φίλτρου
    _lastAnnouncedCount = null;
    _lastAnnouncedError = false;
  }

  // ----------------------------
  // SEMANTIC SUMMARY (SPoT)
  // ----------------------------
  String _buildSemanticSummaryFrom(List<TransactionModel> movements) {
    if (movements.isEmpty) {
      return 'Δεν υπάρχουν κινήσεις για την περίοδο ${ChartHelpers.formatPeriodLabel(widget.selectedPeriod)}.';
    }

    final total = MovementSumPolicy.sum(
      movements,
      MovementSumPolicy.optionsFor(
        MovementSurface.graf6List,
        now: DateTime.now(),
      ),
    );

    return 'Αναλυτική προβολή κινήσεων. '
        'Σύνολο: ${total.count} κινήσεις. '
        'Έσοδα: ${total.countOf(MovementKind.income)} (${ChartHelpers.formatMoney(total.netOf(MovementKind.income))}). '
        'Έξοδα: ${total.countOf(MovementKind.expense)} (${ChartHelpers.formatMoney(total.grossOf(MovementKind.expense))}). '
        'Μεταφορές: ${total.countOf(MovementKind.transfer)}.';
  }

  // ----------------------------
  // UI
  // ----------------------------
  Widget _buildSkeleton(Brightness brightness) {
    final color = brightness == Brightness.dark
        ? Colors.grey.shade800
        : Colors.grey.shade300;

    return ExcludeSemantics(
      child: ListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 5,
        itemBuilder: (_, _) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Container(
            height: 80,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterChips(Brightness brightness) {
    return Semantics(
      label: 'Φίλτρα κινήσεων',
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            _buildFilterChip('all', 'Όλες', Icons.list, brightness),
            const SizedBox(width: 8),
            _buildFilterChip(
              'income',
              'Έσοδα',
              Icons.arrow_downward,
              brightness,
            ),
            const SizedBox(width: 8),
            _buildFilterChip(
              'expense',
              'Έξοδα',
              Icons.arrow_upward,
              brightness,
            ),
            const SizedBox(width: 8),
            _buildFilterChip(
              'transfer',
              'Μεταφορές',
              Icons.swap_horiz,
              brightness,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(
    String value,
    String label,
    IconData icon,
    Brightness brightness,
  ) {
    final isSelected = _filterType == value;

    return Semantics(
      container: true,
      button: true,
      label: 'Φίλτρο $label',
      hint: 'Πατήστε για να φιλτράρετε τις κινήσεις ως $label',
      selected: isSelected,
      enabled: true,
      excludeSemantics: true,
      onTap: () => _onFilterChanged(value),
      child: FilterChip(
        selected: isSelected,
        onSelected: (_) => _onFilterChanged(value),
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(
              child: Icon(
                icon,
                size: 16,
                color: isSelected
                    ? ColorsUI.getPrimary(brightness)
                    : ColorsUI.getTextSecondary(brightness),
              ),
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TypographyUI.labelSmall(brightness).copyWith(
                color: isSelected
                    ? ColorsUI.getPrimary(brightness)
                    : ColorsUI.getTextSecondary(brightness),
              ),
            ),
          ],
        ),
        backgroundColor: ColorsUI.getSurface(brightness),
        selectedColor: ColorsUI.getPrimary(brightness).withValues(alpha: 0.15),
        checkmarkColor: ColorsUI.getPrimary(brightness),
        side: BorderSide(
          color: isSelected
              ? ColorsUI.getPrimary(brightness)
              : ColorsUI.getDivider(brightness),
          width: 1.5,
        ),
      ),
    );
  }

  Widget _buildEmptyState(Brightness brightness) {
    return Semantics(
      label: 'Δεν υπάρχουν κινήσεις',
      excludeSemantics: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: 200),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ExcludeSemantics(
                  child: Icon(
                    Icons.receipt_long_outlined,
                    size: 64,
                    color: ColorsUI.getTextSecondary(brightness),
                  ),
                ),
                const SizedBox(height: 16),
                ExcludeSemantics(
                  child: Text(
                    'Δεν βρέθηκαν κινήσεις',
                    style: TypographyUI.titleMedium(brightness),
                  ),
                ),
                const SizedBox(height: 8),
                ExcludeSemantics(
                  child: Text(
                    'Δεν υπάρχουν κινήσεις για την επιλεγμένη περίοδο',
                    style: TypographyUI.bodyMedium(
                      brightness,
                    ).copyWith(color: ColorsUI.getTextSecondary(brightness)),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTransactionsList(
    List<Map<String, dynamic>> transactions,
    Brightness brightness,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: ListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: transactions.length,
        itemBuilder: (context, index) =>
            _buildTransactionCard(transactions[index], brightness),
      ),
    );
  }

  Widget _buildTransactionCard(
    Map<String, dynamic> transaction,
    Brightness brightness,
  ) {
    final type = transaction['type'] as String;
    final amount = (transaction['amount'] as num).toDouble();
    final date = transaction['date'] as DateTime;
    final accountName = transaction['account_name'] as String;

    final isTransfer = type == 'transfer';
    final isOutgoingTransfer = isTransfer && amount < 0;

    final accountLabel = isTransfer
        ? (isOutgoingTransfer ? 'Από → $accountName' : 'Προς → $accountName')
        : accountName;

    final categoryName = transaction['category_name'] as String;
    final subcategoryName = transaction['subcategory_name'] as String?;
    final notes = transaction['notes'] as String?;

    IconData icon;
    Color color;
    String typeLabel;

    if (type == 'income') {
      icon = Icons.arrow_downward;
      color = ColorsUI.getIncomeColor(brightness);
      typeLabel = 'Έσοδο';
    } else if (type == 'expense') {
      icon = Icons.arrow_upward;
      color = ColorsUI.getExpenseColor(brightness);
      typeLabel = 'Έξοδο';
    } else {
      icon = Icons.swap_horiz;
      color = ColorsUI.getTransferColor(brightness);
      typeLabel = 'Μεταφορά';
    }

    final semanticLabel =
        '$typeLabel στις ${_formatDate(date)}. '
        'Ποσό: ${ChartHelpers.formatMoney(amount.abs())}. '
        'Λογαριασμός: $accountName. '
        'Κατηγορία: $categoryName'
        '${subcategoryName != null ? ', $subcategoryName' : ''}'
        '${notes != null && notes.isNotEmpty ? '. Σημειώσεις: $notes' : ''}.';

    return Semantics(
      label: semanticLabel,
      button: false,
      child: ExcludeSemantics(
        child: Card(
          margin: const EdgeInsets.only(bottom: 8),
          color: ColorsUI.getSurface(brightness),
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: ColorsUI.getDivider(brightness), width: 1),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        subcategoryName != null
                            ? '$categoryName - $subcategoryName'
                            : categoryName,
                        style: TypographyUI.titleSmall(brightness),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),

                      Row(
                        children: [
                          Icon(
                            Icons.account_balance_wallet,
                            size: 12,
                            color: ColorsUI.getTextSecondary(brightness),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              accountLabel,
                              style: TypographyUI.bodySmall(brightness)
                                  .copyWith(
                                    color: ColorsUI.getTextSecondary(
                                      brightness,
                                    ),
                                  ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            Icons.calendar_today,
                            size: 12,
                            color: ColorsUI.getTextSecondary(brightness),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _formatDate(date),
                            style: TypographyUI.bodySmall(brightness).copyWith(
                              color: ColorsUI.getTextSecondary(brightness),
                            ),
                          ),
                        ],
                      ),

                      if (notes != null && notes.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          notes,
                          style: TypographyUI.bodySmall(brightness).copyWith(
                            color: ColorsUI.getTextSecondary(brightness),
                            fontStyle: FontStyle.italic,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(width: 12),

                Text(
                  ChartHelpers.formatMoney(amount.abs()),
                  style: TypographyUI.bodySmall(
                    brightness,
                  ).copyWith(color: color, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final transDate = DateTime(date.year, date.month, date.day);

    if (transDate == today) {
      return 'Σήμερα';
    } else if (transDate == yesterday) {
      return 'Χθες';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  // ----------------------------
  // BUILD
  // ----------------------------
  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;

    final transactionsProvider = context.watch<TransactionsProvider>();
    final accountsProvider = context.watch<AccountsProvider>();
    final categoriesProvider = context.watch<CategoriesProvider>();

    final transactions =
        transactionsProvider.getTransactionsForPeriod(_periodKey);
    final isLoading = transactionsProvider.isLoadingPeriod(_periodKey) &&
        transactions.isEmpty;
    // Το σφάλμα listener δεν κρύβει ό,τι υπάρχει ήδη στην cache.
    final hasError = transactions.isEmpty &&
        transactionsProvider.getErrorForPeriod(_periodKey) != null;

    final filteredMovements = _filteredMovements(transactions);
    final totalCount = filteredMovements.length;
    final shownMovements = filteredMovements.take(_maxRows).toList();

    final entries = _buildEntries(
      shownMovements: shownMovements,
      accountsProvider: accountsProvider,
      categoriesProvider: categoriesProvider,
    );

    final shownCount = entries.length;

    return Semantics(
      container: true,
      label:
          'Αναλυτική προβολή κινήσεων για την περίοδο ${ChartHelpers.formatPeriodLabel(widget.selectedPeriod)}.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildFilterChips(brightness),
          const SizedBox(height: 12),

          if (isLoading)
            Semantics(
              label: 'Φόρτωση κινήσεων',
              liveRegion: true,
              excludeSemantics: true,
              child: _buildSkeleton(brightness),
            )
          else if (hasError) ...[
            Builder(
              builder: (context) {
                _announceErrorOnce();
                return _buildEmptyState(brightness);
              },
            ),
          ] else ...[
            Builder(
              builder: (context) {
                // F1: η ανακοίνωση μετρά ΟΛΕΣ τις κινήσεις, όχι το όριο 100.
                _announceCountIfChanged(totalCount);
                return const SizedBox.shrink();
              },
            ),
            if (totalCount > entries.length)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  'Εμφανίζονται $shownCount από $totalCount',
                  style: TypographyUI.bodySmall(brightness).copyWith(
                    color: ColorsUI.getTextSecondary(brightness),
                  ),
                ),
              ),
            Semantics(
              container: true,
              // F1: η σύνοψη αφορά όλες τις κινήσεις της περιόδου, όχι τις 100.
              label: _buildSemanticSummaryFrom(filteredMovements),
              child: entries.isEmpty
                  ? _buildEmptyState(brightness)
                  : _buildTransactionsList(entries, brightness),
            ),
          ],
        ],
      ),
    );
  }
}
