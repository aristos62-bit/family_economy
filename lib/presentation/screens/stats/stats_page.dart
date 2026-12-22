// ============================================================
// FILE: stats_page.dart
// Path: lib/presentation/screens/stats/stats_page.dart (ή όπου το κρατάς)
// Firebase + Providers (offline-safe) + Export Excel/PDF
// ✅ Compatible with:
//   - AccountsProvider (uuid/name/currency/currentBalance/displayOrder)
//   - CategoriesProvider (getCategoriesByType / getSubcategoriesForCategory)
//   - TransactionsProvider (loadPeriod + cache + listener)
// ============================================================

import 'dart:async';

import 'package:excel/excel.dart' hide Border;
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:provider/provider.dart';

import 'package:family_economy/core/session/session_scope.dart';
import 'package:family_economy/core/theme/ui_tokens.dart';
import 'package:family_economy/core/utils/currency_formatter.dart';
import 'package:family_economy/core/utils/movement_sum_policy.dart';
import 'package:family_economy/core/utils/report_selection.dart';
import 'package:family_economy/core/utils/stats_report_policy.dart';
import 'package:family_economy/core/accessibility/accessibility_service.dart';
import 'package:family_economy/core/messaging/app_messenger.dart';
import 'package:family_economy/core/utils/message_policy.dart';

import 'package:family_economy/providers/accounts_provider.dart';
import 'package:family_economy/providers/categories_provider.dart';
import 'package:family_economy/providers/transactions_provider.dart';
import 'package:family_economy/providers/tags_provider.dart';

import 'report_reference_lookups.dart';

class StatsPage extends StatefulWidget {
  const StatsPage({super.key});

  @override
  State<StatsPage> createState() => _StatsPageState();
}

class _StatsPageState extends State<StatsPage> {
  // ------------------ STATE ------------------

  DateTime? _fromDate;
  DateTime? _toDate;

  bool _includeComments = false;
  bool _isGenerating = false;

  String? _movementType; // 'income' | 'expense'

  // selections by uuid (E148: κοινή πολιτική ReportSelection με stats4)
  final ReportSelection _selection = ReportSelection();
  final Map<String, bool> _expandedCategories = {};

  StatsSortOption _sortBy = StatsSortOption.dateDesc;
  StatsGroupOption _groupBy = StatsGroupOption.none;

  // last report cache
  List<StatsReportRow> _lastReportRows = [];
  DateTime? _lastFromDate;
  DateTime? _lastToDate;
  String? _lastMovementType;
  bool _lastIncludeComments = false;
  StatsSortOption? _lastSortBy;
  StatsGroupOption? _lastGroupBy;

  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy');
  final DateFormat _reportDateTimeFormat = DateFormat('dd/MM/yyyy HH:mm');

  // ✅ avoid spam loadPeriod in build
  bool _loadScheduled = false;
  DateTime? _listeningStart;
  DateTime? _listeningEnd;

  static const String _periodKey = 'STATS_PAGE';

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _fromDate = DateTime(now.year, now.month, 1);
    _toDate = DateTime(now.year, now.month + 1, 0);
    AccessibilityService.announceAfterFirstFrame(
      context,
      'Ανάλυση Εσόδων Εξόδων. '
      'Επιλέξτε χρονικό διάστημα, τύπο κινήσεων και κατηγορίες.',
    );
  }

  // ------------------ HELPERS ------------------

  Future<void> _pickDate({required bool isFrom}) async {
    final initial = isFrom
        ? (_fromDate ?? DateTime.now())
        : (_toDate ?? DateTime.now());

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: isFrom ? 'Ημ/νία από' : 'Ημ/νία έως',
      locale: const Locale('el', 'GR'),
    );

    if (picked == null) return;

    setState(() {
      if (isFrom) {
        _fromDate = picked;
        if (_toDate != null && _toDate!.isBefore(_fromDate!)) {
          _toDate = _fromDate;
        }
      } else {
        _toDate = picked;
        if (_fromDate != null && _toDate!.isBefore(_fromDate!)) {
          _fromDate = _toDate;
        }
      }
    });
    AccessibilityService.announcePolite(
      isFrom
          ? 'Ημερομηνία από: ${_dateFormat.format(picked)}'
          : 'Ημερομηνία έως: ${_dateFormat.format(picked)}',
    );
  }

  void _onToggleMovementType(String type) {
    setState(() {
      if (_movementType == type) {
        _movementType = null;
      } else {
        _movementType = type;
      }

      // reset selections when type changes
      _selection.clearCategorySelections();
      _expandedCategories.clear();
      _lastReportRows = [];
    });
    AccessibilityService.announcePolite(
      _movementType == null
          ? 'Τύπος κινήσεων αποεπιλέχθηκε'
          : (_movementType == 'income'
                ? 'Επιλέχθηκαν Έσοδα'
                : 'Επιλέχθηκαν Έξοδα'),
    );
  }

  void _onToggleAccount(String accountId, bool? value, String name) {
    setState(() {
      _selection.setAccountSelection(accountId, value ?? false);
    });
    AccessibilityService.announcePolite(
      (value ?? false) ? '$name επιλέχθηκε' : '$name αποεπιλέχθηκε',
    );
  }

  void _onToggleComments(bool? value) {
    final next = value ?? !_includeComments;
    setState(() => _includeComments = next);
    AccessibilityService.announcePolite(
      next ? 'Συμπερίληψη σχολίων ενεργή' : 'Συμπερίληψη σχολίων ανενεργή',
    );
  }

  void _toggleCategoryExpansion(String categoryId) {
    setState(() {
      _expandedCategories[categoryId] =
          !(_expandedCategories[categoryId] ?? false);
    });
  }

  void _onCategoryChanged(
    String categoryId,
    bool? value, {
    required String name,
    required List<SubcategoryModel> subs,
  }) {
    final selected = value ?? false;
    setState(() {
      _selection.setCategorySelection(
        categoryId,
        selected,
        subs.map((s) => s.uuid),
      );
      if (selected) _expandedCategories[categoryId] = true;
    });
    AccessibilityService.announcePolite(
      selected ? '$name επιλέχθηκε' : '$name αποεπιλέχθηκε',
    );
  }

  void _onSubcategoryChanged(
    String categoryId,
    String subcategoryId,
    bool? value, {
    required String name,
  }) {
    setState(() {
      _selection.setSubcategorySelection(
        categoryId,
        subcategoryId,
        value ?? false,
      );
    });
    AccessibilityService.announcePolite(
      (value ?? false) ? '$name επιλέχθηκε' : '$name αποεπιλέχθηκε',
    );
  }

  bool _hasSelectedSubcategories(
    List<CategoryModel> visibleCats,
    Map<String, List<SubcategoryModel>> subsByCategory,
  ) {
    return _selection.hasAnyCategorySelection(
      visibleCategoryIds: visibleCats.map((c) => c.uuid),
      activeSubcategoryIdsByCategory: {
        for (final e in subsByCategory.entries)
          e.key: e.value.map((s) => s.uuid).toList(),
      },
    );
  }

  bool _canGenerateReport(
    List<AccountModel> accounts,
    List<CategoryModel> visibleCats,
    Map<String, List<SubcategoryModel>> subsByCategory,
  ) {
    return _fromDate != null &&
        _toDate != null &&
        _movementType != null &&
        _selection.hasAnyAccountSelection(
          visibleAccountIds: accounts.map((a) => a.uuid),
        ) &&
        _hasSelectedSubcategories(visibleCats, subsByCategory);
  }

  double _calculateTotal(List<StatsReportRow> rows) {
    return StatsReportPolicy.total(rows);
  }

  // ------------------ OFFLINE-SAFE: Load period from TransactionsProvider ------------------

  void _ensureTransactionsListener({
    required TransactionsProvider transactionsP,
    required DateTime from,
    required DateTime to,
  }) {
    final rangeChanged =
        _listeningStart == null ||
        _listeningEnd == null ||
        _listeningStart != from ||
        _listeningEnd != to;

    if (!rangeChanged || _loadScheduled) return;

    _listeningStart = from;
    _listeningEnd = to;
    _loadScheduled = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadScheduled = false;
      if (!mounted) return;

      transactionsP.loadPeriod(_periodKey, from, to);
    });
  }

  // ------------------ REPORT GENERATION ------------------

  Future<void> _generateReport({
    required AccountsProvider accountsP,
    required CategoriesProvider categoriesP,
    required TransactionsProvider transactionsP,
    required List<CategoryModel> visibleCategories,
    required Map<String, List<SubcategoryModel>> subsByCategory,
  }) async {
    if (_fromDate == null || _toDate == null) {
      AppMessenger.error(context, 'Παρακαλώ επιλέξτε χρονικό διάστημα.');
      return;
    }

    if (_movementType == null) {
      AppMessenger.error(context, 'Παρακαλώ επιλέξτε Έσοδα ή Έξοδα.');
      return;
    }

    final visibleAccounts = <AccountModel>[
      ...accountsP.accounts,
      ...accountsP.archivedAccounts,
    ];
    if (!_selection.hasAnyAccountSelection(
      visibleAccountIds: visibleAccounts.map((a) => a.uuid),
    )) {
      AppMessenger.warning(
        context,
        'Παρακαλώ επιλέξτε τουλάχιστον έναν λογαριασμό.',
      );
      return;
    }

    if (!_hasSelectedSubcategories(visibleCategories, subsByCategory)) {
      AppMessenger.warning(
        context,
        'Παρακαλώ επιλέξτε τουλάχιστον μία κατηγορία ή υποκατηγορία.',
      );
      return;
    }

    // Πύλη φόρτωσης: μην βγάζεις αναφορά πριν έρθει το snapshot της περιόδου.
    // Το κείμενο σφάλματος του provider δεν προβάλλεται (μόνο μέσω allowlist).
    if (transactionsP.getErrorForPeriod(_periodKey) != null) {
      AppMessenger.error(
        context,
        MessagePolicy.actionError('φόρτωσης κινήσεων'),
      );
      return;
    }
    if (!transactionsP.isPeriodReady(_periodKey, _fromDate!, _toDate!)) {
      AppMessenger.warning(context, MessagePolicy.periodStillLoading);
      return;
    }

    setState(() => _isGenerating = true);

    try {
      final from = DateTime(
        _fromDate!.year,
        _fromDate!.month,
        _fromDate!.day,
        0,
        0,
        0,
      );
      final to = DateTime(
        _toDate!.year,
        _toDate!.month,
        _toDate!.day,
        23,
        59,
        59,
      );

      // E148: κοινά φίλτρα επιλογής (collapse πλήρους επιλογής: όλα επιλεγμένα
      // → κενά σύνολα = χωρίς περιορισμό). E114/AUD-060 «χωρίς υποκατηγορία»
      // και ορφανές μόνο για πλήρως επιλεγμένες κατηγορίες.
      final selectionFilters = _selection.filterSets(
        visibleAccountIds: visibleAccounts.map((a) => a.uuid),
        visibleCategoryIds: visibleCategories.map((c) => c.uuid),
        activeSubcategoryIdsByCategory: {
          for (final e in subsByCategory.entries)
            e.key: e.value.map((s) => s.uuid).toList(),
        },
      );

      // ✅ SPoT: το είδος κίνησης από το doc, όχι από τον κατάλογο.
      final filtered = MovementSumPolicy.filter(
        transactionsP.getTransactionsForPeriod(_periodKey),
        MovementSumPolicy.optionsFor(
          MovementSurface.statsReport,
          now: DateTime.now(),
          from: from,
          to: to,
          accountIds: selectionFilters.accountIds,
          categoryIds: selectionFilters.categoryIds,
          subcategoryIds: selectionFilters.subcategoryIds,
          withoutSubcategoryCategoryIds:
              selectionFilters.withoutSubcategoryCategoryIds,
          orphanSubcategoryCategoryIds:
              selectionFilters.orphanSubcategoryCategoryIds,
          kind: _movementType == 'income'
              ? MovementKind.income
              : _movementType == 'expense'
                  ? MovementKind.expense
                  : null,
        ),
      );

      if (filtered.isEmpty) {
        if (!mounted) return;

        setState(() {
          _isGenerating = false;
          _lastReportRows = [];
        });

        Future.delayed(Duration.zero, () {
          if (!mounted) return;
          AppMessenger.info(
            context,
            'Δεν βρέθηκαν κινήσεις για τα κριτήρια που επιλέξατε.',
          );
        });

        return;
      }

      // Build report rows with provider lookups
      final rows = <StatsReportRow>[];
      final tagsProvider = context.read<TagsProvider>();
      final resolveReportReferences = buildReportReferenceResolver(
        accounts: accountsP,
        categories: categoriesP,
      );
      for (final t in filtered) {
        final refs = resolveReportReferences(
          rawAccountId: t.accountId,
          rawCategoryId: t.categoryId,
          rawSubcategoryId: t.subcategoryId,
        );

        final tagModels = tagsProvider.getTagsByIds(t.tagIds);
        final tagNames = StatsTagReportPolicy.formatTagNames(
          tagModels.map(
            (tg) => StatsTagRef(id: tg.uuid, name: tg.name, color: tg.color),
          ),
        );

        rows.add(
          StatsReportRow(
            date: t.date,
            accountId: refs.accountId,
            accountName: refs.accountName,
            categoryId: refs.categoryId,
            categoryName: refs.categoryName,
            categoryOrphan: refs.categoryOrphan,
            subcategoryId: refs.subcategoryId,
            subcategoryName: refs.subcategoryName,
            subcategoryOrphan: refs.subcategoryOrphan,
            amount: t.amount,
            notes: t.notes,
            tagNames: tagNames, // ✅ ΝΕΟ
          ),
        );
      }

      _applySorting(rows);

      _lastReportRows = rows;
      _lastFromDate = _fromDate;
      _lastToDate = _toDate;
      _lastMovementType = _movementType;
      _lastIncludeComments = _includeComments;
      _lastSortBy = _sortBy;
      _lastGroupBy = _groupBy;

      if (!mounted) return;
      setState(() => _isGenerating = false);
      _showReportPreviewDialog();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isGenerating = false);
      AppMessenger.error(
        context,
        MessagePolicy.fromError(e, action: 'δημιουργίας report'),
      );
    }
  }

  void _applySorting(List<StatsReportRow> rows) {
    StatsReportPolicy.sortRows(rows, _sortBy);
  }

  List<StatsReportGroup<StatsReportRow>> _groupRows(
    List<StatsReportRow> rows,
  ) {
    return StatsReportPolicy.groupRows(
      rows,
      _groupBy,
      dayLabel: _dateFormat.format,
      monthLabel: (d) => DateFormat('MMMM yyyy', 'el_GR').format(d),
    );
  }

  Map<String, double> _calculateSubtotals(
    List<StatsReportGroup<StatsReportRow>> grouped,
  ) {
    return StatsReportPolicy.subtotals(grouped);
  }

  // ------------------ PREVIEW DIALOG ------------------

  void _showReportPreviewDialog() {
    final grouped = _groupRows(_lastReportRows);
    final subtotals = _calculateSubtotals(grouped);
    final grandTotal = _calculateTotal(_lastReportRows);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: context.cSurface,
          title: const Text('Προεπισκόπηση Αναφοράς'),
          content: SizedBox(
            width: double.maxFinite,
            height: MediaQuery.of(context).size.height * 0.7,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_lastFromDate != null && _lastToDate != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6.0),
                    child: Text(
                      'Περίοδος: ${_dateFormat.format(_lastFromDate!)} – ${_dateFormat.format(_lastToDate!)}',
                      style: TextStyle(color: context.cText2, fontSize: 12),
                    ),
                  ),
                if (_lastMovementType != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6.0),
                    child: Text(
                      'Τύπος: ${_lastMovementType == 'income' ? 'Έσοδα' : 'Έξοδα'}',
                      style: TextStyle(color: context.cText2, fontSize: 12),
                    ),
                  ),
                Container(
                  padding: const EdgeInsets.all(12.0),
                  margin: const EdgeInsets.only(bottom: 8.0),
                  decoration: BoxDecoration(
                    color: context.cPrimary.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: context.cPrimary.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'ΓΕΝΙΚΟ ΣΥΝΟΛΟ:',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: context.cText,
                        ),
                      ),
                      Semantics(
                        label:
                            'Γενικό σύνολο ${CurrencyFormatter.format(grandTotal.abs())}',
                        child: ExcludeSemantics(
                          child: Text(
                            CurrencyFormatter.format(grandTotal.abs()),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: context.cPrimary,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(color: context.cText2.withValues(alpha: 0.25)),
                Flexible(
                  child: SingleChildScrollView(
                    child: _buildGroupedReportTable(grouped, subtotals),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton.icon(
              onPressed: _exportToExcel,
              icon: const ExcludeSemantics(child: Icon(Icons.table_chart)),
              label: const Text('Excel'),
            ),
            TextButton.icon(
              onPressed: _exportToPdf,
              icon: const ExcludeSemantics(child: Icon(Icons.picture_as_pdf)),
              label: const Text('PDF'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Κλείσιμο'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildGroupedReportTable(
    List<StatsReportGroup<StatsReportRow>> grouped,
    Map<String, double> subtotals,
  ) {
    final List<Widget> sections = [];

    for (final group in grouped) {
      final groupName = group.label;
      final rows = group.rows;
      sections.add(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_groupBy != StatsGroupOption.none)
              Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 8.0,
                  horizontal: 12.0,
                ),
                margin: const EdgeInsets.only(top: 12.0, bottom: 4.0),
                decoration: BoxDecoration(
                  color: context.cSurface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: context.cText2.withValues(alpha: 0.20),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        groupName,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: context.cText,
                        ),
                      ),
                    ),
                    Text(
                      CurrencyFormatter.format(subtotals[group.key]!.abs()),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: context.cPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columnSpacing: 16.0,
                horizontalMargin: 8.0,
                columns: [
                  const DataColumn(label: Text('Ημ/νία')),
                  if (_groupBy != StatsGroupOption.account)
                    const DataColumn(label: Text('Λογαριασμός')),
                  if (_groupBy != StatsGroupOption.category &&
                      _groupBy != StatsGroupOption.subcategory)
                    const DataColumn(label: Text('Κατηγορία')),
                  if (_groupBy != StatsGroupOption.subcategory)
                    const DataColumn(label: Text('Υποκατηγορία')),
                  const DataColumn(label: Text('Ποσό')),
                  const DataColumn(label: Text('Tags')), // ✅ ΝΕΟ
                  if (_lastIncludeComments)
                    const DataColumn(label: Text('Σχόλια')),
                ],
                rows: rows.map((r) {
                  final cells = <DataCell>[
                    DataCell(Text(_dateFormat.format(r.date))),
                    if (_groupBy != StatsGroupOption.account)
                      DataCell(Text(r.accountName)),
                    if (_groupBy != StatsGroupOption.category &&
                        _groupBy != StatsGroupOption.subcategory)
                      DataCell(Text(r.categoryName)),
                    if (_groupBy != StatsGroupOption.subcategory)
                      DataCell(Text(r.subcategoryName)),
                    DataCell(Text(CurrencyFormatter.format(r.amount.abs()))),
                    DataCell(Text(r.tagNames)), // ✅ ΝΕΟ
                  ];
                  if (_lastIncludeComments) {
                    cells.add(DataCell(Text((r.notes ?? '').toString())));
                  }
                  return DataRow(cells: cells);
                }).toList(),
              ),
            ),
          ],
        ),
      );
    }

    return Column(children: sections);
  }

  // ------------------ EXPORT EXCEL ------------------

  Future<void> _exportToExcel() async {
    if (_lastReportRows.isEmpty) {
      AppMessenger.warning(
        context,
        'Δεν υπάρχει διαθέσιμο report προς εξαγωγή.',
      );
      return;
    }

    try {
      final excel = Excel.createExcel();
      for (final name in excel.sheets.keys.toList()) {
        excel.delete(name);
      }
      final sheet = excel['Αναφορά'];
      excel.setDefaultSheet('Αναφορά');

      final reportGeneratedAt = DateTime.now();

      sheet.appendRow([
        TextCellValue('Ημερομηνία Αναφοράς:'),
        TextCellValue(_reportDateTimeFormat.format(reportGeneratedAt)),
      ]);
      sheet.appendRow([TextCellValue('')]);

      sheet.appendRow([
        TextCellValue('Περίοδος:'),
        TextCellValue(
          '${_dateFormat.format(_lastFromDate!)} - ${_dateFormat.format(_lastToDate!)}',
        ),
      ]);
      sheet.appendRow([
        TextCellValue('Τύπος:'),
        TextCellValue(_lastMovementType == 'income' ? 'Έσοδα' : 'Έξοδα'),
      ]);
      sheet.appendRow([TextCellValue('')]);

      if (_lastSortBy != null) {
        sheet.appendRow([
          TextCellValue('Ταξινόμηση:'),
          TextCellValue(_lastSortBy!.label),
        ]);
      }
      if (_lastGroupBy != null) {
        sheet.appendRow([
          TextCellValue('Ομαδοποίηση:'),
          TextCellValue(_lastGroupBy!.label),
        ]);
      }
      sheet.appendRow([TextCellValue('')]);

      final grouped = _groupRows(_lastReportRows);
      final subtotals = _calculateSubtotals(grouped);
      final grandTotal = _calculateTotal(_lastReportRows);

      final headers = <String>[
        'Ημ/νία',
        'Λογαριασμός',
        'Κατηγορία',
        'Υποκατηγορία',
        'Ποσό',
        'Tags',
      ];
      if (_lastIncludeComments) headers.add('Σχόλια');

      sheet.appendRow(headers.map((h) => TextCellValue(h)).toList());

      for (final group in grouped) {
        final groupName = group.label;
        final rows = group.rows;
        if (_groupBy != StatsGroupOption.none) {
          sheet.appendRow([
            TextCellValue(''),
            TextCellValue(groupName),
            TextCellValue(''),
            TextCellValue(''),
            TextCellValue(
              'Υποσύνολο: ${CurrencyFormatter.format(subtotals[group.key]!.abs())}',
            ),
          ]);
        }

        for (final r in rows) {
          final row = <CellValue>[
            TextCellValue(_dateFormat.format(r.date)),
            TextCellValue(r.accountName),
            TextCellValue(r.categoryName),
            TextCellValue(r.subcategoryName),
            TextCellValue(CurrencyFormatter.format(r.amount.abs())),
            TextCellValue(r.tagNames),
          ];
          if (_lastIncludeComments) {
            row.add(TextCellValue((r.notes ?? '').toString()));
          }
          sheet.appendRow(row);
        }

        if (_groupBy != StatsGroupOption.none) {
          sheet.appendRow([TextCellValue('')]);
        }
      }

      sheet.appendRow([TextCellValue('')]);
      sheet.appendRow([
        TextCellValue(''),
        TextCellValue(''),
        TextCellValue(''),
        TextCellValue('ΓΕΝΙΚΟ ΣΥΝΟΛΟ:'),
        TextCellValue(CurrencyFormatter.format(grandTotal.abs())),
      ]);

      final bytes = excel.encode();
      if (bytes == null) {
        if (!mounted) return;
        AppMessenger.error(context, 'Σφάλμα κατά τη δημιουργία του Excel.');
        return;
      }

      final ts = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
      final fileName = 'Αναφορά_Στατιστικών_$ts.xlsx';

      final savePath = await FilePicker.platform.saveFile(
        dialogTitle: 'Αποθήκευση Αναφοράς Excel',
        fileName: fileName,
        type: FileType.custom,
        allowedExtensions: ['xlsx'],
        bytes: Uint8List.fromList(bytes),
      );

      if (savePath == null) return;
      if (!mounted) return;

      AppMessenger.success(context, 'Το Excel αποθηκεύτηκε επιτυχώς!');
    } catch (e) {
      if (!mounted) return;
      AppMessenger.error(
        context,
        MessagePolicy.fromError(e, action: 'εξαγωγής Excel'),
      );
    }
  }

  // ------------------ EXPORT PDF ------------------

  Future<void> _exportToPdf() async {
    if (_lastReportRows.isEmpty) {
      AppMessenger.warning(
        context,
        'Δεν υπάρχει διαθέσιμο report προς εξαγωγή.',
      );
      return;
    }

    try {
      final ttf = pw.Font.ttf(
        await rootBundle.load('assets/fonts/NotoSans-Regular.ttf'),
      );

      final pdf = pw.Document();

      final grouped = _groupRows(_lastReportRows);
      final subtotals = _calculateSubtotals(grouped);
      final grandTotal = _calculateTotal(_lastReportRows);

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          theme: pw.ThemeData.withFont(
            base: ttf,
            bold: ttf,
            italic: ttf,
            boldItalic: ttf,
          ),
          build: (context) {
            final content = <pw.Widget>[];

            content.add(
              pw.Header(
                level: 0,
                child: pw.Text(
                  'Αναφορά Στατιστικών',
                  style: pw.TextStyle(
                    fontSize: 20,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
            );

            final reportGeneratedAt = DateTime.now();

            content.add(
              pw.Text(
                'Ημερομηνία Αναφοράς: ${_reportDateTimeFormat.format(reportGeneratedAt)}',
                style: const pw.TextStyle(fontSize: 11),
              ),
            );

            content.add(pw.SizedBox(height: 6));

            content.add(
              pw.Text(
                'Περίοδος: ${_dateFormat.format(_lastFromDate!)} - ${_dateFormat.format(_lastToDate!)}',
                style: const pw.TextStyle(fontSize: 12),
              ),
            );

            content.add(
              pw.Text(
                'Τύπος: ${_lastMovementType == "income" ? "Έσοδα" : "Έξοδα"}',
                style: const pw.TextStyle(fontSize: 12),
              ),
            );

            content.add(pw.SizedBox(height: 12));

            content.add(
              pw.Container(
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('#E3F2FD'),
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'Γενικό Σύνολο:',
                      style: pw.TextStyle(
                        fontSize: 14,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      CurrencyFormatter.format(grandTotal.abs()),
                      style: pw.TextStyle(
                        fontSize: 14,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            );

            content.add(pw.SizedBox(height: 12));

            for (final group in grouped) {
              final groupName = group.label;
              final rows = group.rows;
              if (_groupBy != StatsGroupOption.none) {
                content.add(
                  pw.Container(
                    padding: const pw.EdgeInsets.all(6),
                    margin: const pw.EdgeInsets.only(top: 10, bottom: 4),
                    color: PdfColor.fromHex('#EEEEEE'),
                    child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                          groupName,
                          style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold,
                            fontSize: 11,
                          ),
                        ),
                        pw.Text(
                          'Υποσύνολο: ${CurrencyFormatter.format(subtotals[group.key]!.abs())}',
                          style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              final headers = [
                'Ημ/νία',
                'Λογαριασμός',
                'Κατηγορία',
                'Υποκατηγορία',
                'Ποσό',
                'Tags',
                if (_lastIncludeComments) 'Σχόλια',
              ];

              final data = rows.map((r) {
                return [
                  _dateFormat.format(r.date),
                  r.accountName,
                  r.categoryName,
                  r.subcategoryName,
                  CurrencyFormatter.format(r.amount.abs()),
                  r.tagNames,
                  if (_lastIncludeComments) (r.notes ?? ''),
                ];
              }).toList();

              content.add(
                pw.TableHelper.fromTextArray(
                  headers: headers,
                  data: data,
                  headerStyle: pw.TextStyle(
                    fontSize: 10,
                    fontWeight: pw.FontWeight.bold,
                  ),
                  cellStyle: const pw.TextStyle(fontSize: 9),
                  headerDecoration: pw.BoxDecoration(
                    color: PdfColor.fromHex('#DDDDDD'),
                  ),
                  border: pw.TableBorder.all(
                    color: PdfColor.fromHex('#BBBBBB'),
                  ),
                  cellPadding: const pw.EdgeInsets.all(4),
                ),
              );
            }

            return content;
          },
        ),
      );

      final bytes = await pdf.save();

      final ts = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
      final fileName = 'Αναφορά_Στατιστικών_$ts.pdf';

      final savePath = await FilePicker.platform.saveFile(
        dialogTitle: 'Αποθήκευση Αναφοράς PDF',
        fileName: fileName,
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        bytes: Uint8List.fromList(bytes),
      );

      if (savePath == null) return;
      if (!mounted) return;

      AppMessenger.success(context, 'Το PDF αποθηκεύτηκε επιτυχώς!');
    } catch (e) {
      if (!mounted) return;
      AppMessenger.error(
        context,
        MessagePolicy.fromError(e, action: 'εξαγωγής PDF'),
      );
    }
  }

  // ------------------ BUILD UI ------------------

  @override
  Widget build(BuildContext context) {
    // keep session available like other pages
    final _ = context.session.userId;

    return Consumer3<
      AccountsProvider,
      CategoriesProvider,
      TransactionsProvider
    >(
      builder: (context, accountsP, categoriesP, transactionsP, _) {
        // Handle loading gracefully (providers are real-time)
        final from = _fromDate ?? DateTime.now();
        final to = _toDate ?? DateTime.now();

        // ✅ load transactions period (offline-safe)
        _ensureTransactionsListener(
          transactionsP: transactionsP,
          from: from,
          to: to,
        );

        // ACCOUNTS (E28: ενεργοί + αρχειοθετημένοι — 0 νέα reads)
        final accounts = <AccountModel>[
          ...accountsP.accounts,
          ...accountsP.archivedAccounts,
        ];

        // CATEGORIES (provider already sorts by displayOrder)
        final visibleCategories = _movementType == null
            ? <CategoryModel>[]
            : categoriesP.getCategoriesByType(_movementType!);

        // SUBCATEGORIES (provider already sorts by displayOrder)
        final subsByCategory = <String, List<SubcategoryModel>>{};
        for (final cat in visibleCategories) {
          subsByCategory[cat.uuid] = categoriesP.getSubcategoriesForCategory(
            cat.uuid,
          );
          // TAGS (provider
          context.watch<TagsProvider>();
          // final tags = tagsProvider.tags;
        }

        // E148: ενιαίος συγχρονισμός επιλογής (ίδια πολιτική ReportSelection
        // με stats4). Οι νέες κατηγορίες/λογαριασμοί ξεκινούν ξετσεκαρισμένοι
        // και οι νέες υποκατηγορίες παίρνουν `wasFullySelected` (AUD-060).
        _selection.syncAccounts(
          accounts.map((a) => a.uuid),
          defaultSelected: false,
        );
        final visibleCategoryIds = visibleCategories.map((c) => c.uuid).toSet();
        _expandedCategories.removeWhere(
          (k, _) => !visibleCategoryIds.contains(k),
        );
        _selection.syncCategories(
          visibleCategoryIds,
          defaultSelected: false,
        );
        for (final cat in visibleCategories) {
          _expandedCategories.putIfAbsent(cat.uuid, () => false);
          final subs = subsByCategory[cat.uuid] ?? const <SubcategoryModel>[];
          _selection.syncSubcategories(
            cat.uuid,
            subs.map((s) => s.uuid),
            newDefault: NewSubcategoryDefault.wasFullySelected,
          );
        }

        final canGenerate = _canGenerateReport(
          accounts,
          visibleCategories,
          subsByCategory,
        );

        return Scaffold(
          backgroundColor: context.cBg,
          body: SafeArea(
            child: Column(
              children: [
                // Header
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.only(
                    top: 18,
                    bottom: 18,
                    left: 16,
                    right: 16,
                  ),
                  decoration: BoxDecoration(
                    color: context.cPrimary,
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(16),
                      bottomRight: Radius.circular(16),
                    ),
                  ),
                  child: Row(
                    children: [
                      AccessibilityService.semanticButton(
                        label: 'Πίσω',
                        onPressed: () => Navigator.pop(context),
                        child: InkWell(
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: context.cOnPrimary.withValues(alpha: 0.15),
                              shape: BoxShape.circle,
                            ),
                            child: ExcludeSemantics(
                              child: Icon(
                                Icons.arrow_back,
                                color: context.cOnPrimary,
                                size: 22,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            'Ανάλυση Εσόδων Εξόδων',
                            style: TextStyle(
                              color: context.cOnPrimary,
                              fontSize: 20,
                              fontWeight: FontWeight.normal,
                              shadows: const [
                                Shadow(
                                  color: Colors.black54,
                                  blurRadius: 6,
                                  offset: Offset(0, 1),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(
                      top: 10,
                      left: 16,
                      right: 16,
                    ),
                    child: ListView(
                      children: [
                        _buildDateRangeCard(),
                        const SizedBox(height: 10),
                        _buildTypeCard(),
                        const SizedBox(height: 10),

                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          child: _movementType != null
                              ? _buildAccountsCard(accounts)
                              : const SizedBox.shrink(),
                        ),

                        const SizedBox(height: 10),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          child:
                              _movementType != null &&
                                  _selection.selectedAccounts
                                      .containsValue(true)
                              ? _buildCategoriesCard(
                                  visibleCategories,
                                  subsByCategory,
                                )
                              : const SizedBox.shrink(),
                        ),

                        const SizedBox(height: 10),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          child: _selection.selectedCategories
                                  .containsValue(true)
                              ? _buildSortingGroupingCard()
                              : const SizedBox.shrink(),
                        ),

                        const SizedBox(height: 10),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          child: _selection.selectedCategories
                                  .containsValue(true)
                              ? _buildCommentsCheckbox()
                              : const SizedBox.shrink(),
                        ),

                        const SizedBox(height: 16),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          child: canGenerate
                              ? _buildSummaryCard()
                              : const SizedBox.shrink(),
                        ),

                        const SizedBox(height: 16),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          child: canGenerate
                              ? _buildGenerateButton(
                                  canGenerate: canGenerate,
                                  onPressed: () {
                                    AccessibilityService.announcePolite(
                                      'Δημιουργία αναφοράς...',
                                    );
                                    _generateReport(
                                      accountsP: accountsP,
                                      categoriesP: categoriesP,
                                      transactionsP: transactionsP,
                                      visibleCategories: visibleCategories,
                                      subsByCategory: subsByCategory,
                                    );
                                  },
                                )
                              : const SizedBox.shrink(),
                        ),

                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ------------------ UI SECTIONS ------------------

  Widget _buildDateRangeCard() {
    return Card(
      elevation: 2,
      color: context.cSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ExcludeSemantics(
                  child: Icon(
                    Icons.calendar_month,
                    color: context.cPrimary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 8),
                Semantics(
                  header: true,
                  child: Text(
                    'Χρονικό Διάστημα',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: context.cText,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: AccessibilityService.semanticButton(
                    label:
                        'Ημερομηνία από: ${_fromDate == null ? 'Μη επιλεγμένη' : _dateFormat.format(_fromDate!)}',
                    onPressed: () => _pickDate(isFrom: true),
                    child: InkWell(
                      onTap: () => _pickDate(isFrom: true),
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: 'Από',
                          border: const OutlineInputBorder(),
                          prefixIcon: const ExcludeSemantics(
                            child: Icon(Icons.calendar_today),
                          ),
                          isDense: true,
                        ),
                        child: ExcludeSemantics(
                          child: Text(
                            _fromDate == null
                                ? 'Επιλογή ημερομηνίας'
                                : _dateFormat.format(_fromDate!),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AccessibilityService.semanticButton(
                    label:
                        'Ημερομηνία έως: ${_toDate == null ? 'Μη επιλεγμένη' : _dateFormat.format(_toDate!)}',
                    onPressed: () => _pickDate(isFrom: false),
                    child: InkWell(
                      onTap: () => _pickDate(isFrom: false),
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: 'Έως',
                          border: const OutlineInputBorder(),
                          prefixIcon: const ExcludeSemantics(
                            child: Icon(Icons.calendar_today),
                          ),
                          isDense: true,
                        ),
                        child: ExcludeSemantics(
                          child: Text(
                            _toDate == null
                                ? 'Επιλογή ημερομηνίας'
                                : _dateFormat.format(_toDate!),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeCard() {
    return Card(
      elevation: 2,
      color: context.cSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(
                'Τύπος Κινήσεων',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: context.cText,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Επιλέξτε Έσοδα ή Έξοδα (όχι και τα δύο)',
              style: TextStyle(color: context.cText2, fontSize: 12),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: AccessibilityService.semanticButton(
                    label:
                        'Έσοδα, '
                        '${_movementType == 'income' ? 'επιλεγμένο' : 'μη επιλεγμένο'}',
                    onPressed: () => _onToggleMovementType('income'),
                    child: CheckboxListTile(
                      dense: true,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: const Text('Έσοδα'),
                      value: _movementType == 'income',
                      onChanged: (_) => _onToggleMovementType('income'),
                    ),
                  ),
                ),
                Expanded(
                  child: AccessibilityService.semanticButton(
                    label:
                        'Έξοδα, '
                        '${_movementType == 'expense' ? 'επιλεγμένο' : 'μη επιλεγμένο'}',
                    onPressed: () => _onToggleMovementType('expense'),
                    child: CheckboxListTile(
                      dense: true,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: const Text('Έξοδα'),
                      value: _movementType == 'expense',
                      onChanged: (_) => _onToggleMovementType('expense'),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAccountsCard(List<AccountModel> accounts) {
    return Card(
      elevation: 2,
      color: context.cSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(
                'Λογαριασμοί',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: context.cText,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Επιλέξτε έναν ή περισσότερους λογαριασμούς',
              style: TextStyle(color: context.cText2, fontSize: 12),
            ),
            const SizedBox(height: 8),
            ...accounts.map((acc) {
              final selected =
                  _selection.selectedAccounts[acc.uuid] ?? false;
              final balanceText =
                  'Υπόλοιπο: ${CurrencyFormatter.format(acc.currentBalance)}';
              return AccessibilityService.semanticButton(
                label:
                    '${acc.name}'
                    '${acc.isArchived ? ', Αρχειοθετημένος' : ''}, '
                    '$balanceText, '
                    '${selected ? 'επιλεγμένο' : 'μη επιλεγμένο'}',
                onPressed: () =>
                    _onToggleAccount(acc.uuid, !selected, acc.name),
                child: CheckboxListTile(
                  dense: true,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(acc.name),
                  subtitle: Text(
                    acc.isArchived
                        ? '$balanceText · Αρχειοθετημένος'
                        : balanceText,
                  ),
                  value: selected,
                  onChanged: (val) =>
                      _onToggleAccount(acc.uuid, val, acc.name),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoriesCard(
    List<CategoryModel> visibleCategories,
    Map<String, List<SubcategoryModel>> subsByCategory,
  ) {
    return Card(
      elevation: 2,
      color: context.cSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(
                'Κατηγορίες & Υποκατηγορίες',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: context.cText,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Η σειρά είναι σύμφωνα με display_order της βάσης.',
              style: TextStyle(color: context.cText2, fontSize: 12),
            ),
            const SizedBox(height: 8),
            ...visibleCategories.map((cat) {
              final catSelected =
                  _selection.selectedCategories[cat.uuid] ?? false;
              final subs = subsByCategory[cat.uuid] ?? [];
              final isExpanded = _expandedCategories[cat.uuid] ?? false;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: AccessibilityService.semanticButton(
                          label:
                              '${cat.name}, '
                              '${catSelected ? 'επιλεγμένο' : 'μη επιλεγμένο'}',
                          onPressed: () => _onCategoryChanged(
                            cat.uuid,
                            !catSelected,
                            name: cat.name,
                            subs: subs,
                          ),
                          child: CheckboxListTile(
                            dense: true,
                            controlAffinity: ListTileControlAffinity.leading,
                            title: Text(cat.name),
                            value: catSelected,
                            onChanged: (val) => _onCategoryChanged(
                              cat.uuid,
                              val,
                              name: cat.name,
                              subs: subs,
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
                                color: context.cPrimary,
                              ),
                            ),
                            onPressed: () => _toggleCategoryExpansion(cat.uuid),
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
                            return Column(
                              children: [
                                AccessibilityService.semanticButton(
                                  label:
                                      '${s.name}, '
                                      '${selected ? 'επιλεγμένο' : 'μη επιλεγμένο'}',
                                  onPressed: () => _onSubcategoryChanged(
                                    cat.uuid,
                                    s.uuid,
                                    !selected,
                                    name: s.name,
                                  ),
                                  child: CheckboxListTile(
                                    dense: true,
                                    controlAffinity:
                                        ListTileControlAffinity.leading,
                                    title: Text(
                                      s.name,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    value: selected,
                                    onChanged: (val) => _onSubcategoryChanged(
                                      cat.uuid,
                                      s.uuid,
                                      val,
                                      name: s.name,
                                    ),
                                  ),
                                ),
                                ExcludeSemantics(
                                  child: Divider(
                                    height: 1,
                                    color: context.cText2.withValues(
                                      alpha: 0.20,
                                    ),
                                  ),
                                ),
                              ],
                            );
                          }),
                        ],
                      ),
                    ),
                  ExcludeSemantics(
                    child: Divider(
                      height: 1,
                      color: context.cText2.withValues(alpha: 0.20),
                    ),
                  ),
                ],
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildSortingGroupingCard() {
    return Card(
      elevation: 2,
      color: context.cSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(
                'Ταξινόμηση & Ομαδοποίηση',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: context.cText,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Ταξινόμηση:',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: context.cText,
              ),
            ),
            const SizedBox(height: 4),
            DropdownButtonFormField<StatsSortOption>(
              initialValue: _sortBy,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                isDense: true,
                prefixIcon: ExcludeSemantics(child: Icon(Icons.sort)),
              ),
              items: StatsSortOption.values
                  .map(
                    (o) => DropdownMenuItem(
                      value: o,
                      child: Text(
                        o.label,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (val) {
                if (val == null) return;
                setState(() => _sortBy = val);
              },
            ),
            const SizedBox(height: 12),
            Text(
              'Ομαδοποίηση:',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: context.cText,
              ),
            ),
            const SizedBox(height: 4),
            DropdownButtonFormField<StatsGroupOption>(
              initialValue: _groupBy,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                isDense: true,
                prefixIcon: ExcludeSemantics(child: Icon(Icons.grid_view)),
              ),
              items: StatsGroupOption.values
                  .map(
                    (o) => DropdownMenuItem(
                      value: o,
                      child: Text(
                        o.label,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (val) {
                if (val == null) return;
                setState(() => _groupBy = val);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCommentsCheckbox() {
    return Card(
      elevation: 2,
      color: context.cSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: AccessibilityService.semanticButton(
        label:
            'Σχόλια κινήσεων, '
            '${_includeComments ? 'επιλεγμένο' : 'μη επιλεγμένο'}',
        onPressed: () => _onToggleComments(!_includeComments),
        child: CheckboxListTile(
          controlAffinity: ListTileControlAffinity.leading,
          title: const Text('Σχόλια κινήσεων'),
          subtitle: const Text(
            'Αν επιλεγεί, στο report θα εμφανίζονται και τα σχόλια των κινήσεων',
          ),
          value: _includeComments,
          onChanged: _onToggleComments,
        ),
      ),
    );
  }

  Widget _buildSummaryCard() {
    final selectedAccountsCount = _selection.selectedAccounts.values
        .where((v) => v)
        .length;
    final selectedCategoriesCount = _selection.selectedCategories.values
        .where((v) => v)
        .length;

    int selectedSubcategoriesCount = 0;
    _selection.selectedSubcategories.forEach((_, subMap) {
      selectedSubcategoriesCount += subMap.values.where((v) => v).length;
    });

    final periodText = (_fromDate != null && _toDate != null)
        ? '${_dateFormat.format(_fromDate!)} - ${_dateFormat.format(_toDate!)}'
        : '-';

    final bg = (context.brightness == Brightness.dark)
        ? context.cSurface
        : context.cPrimary.withValues(alpha: 0.08);

    final fg = ColorsUI.getAccessibleTextColor(bg);

    return Card(
      elevation: 3,
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: context.cPrimary.withValues(alpha: 0.35),
          width: 1.2,
        ),
      ),
      child: IconTheme.merge(
        data: IconThemeData(color: fg),
        child: DefaultTextStyle.merge(
          style: TextStyle(color: fg),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ExcludeSemantics(
                      child: Icon(
                        Icons.summarize,
                        color: context.cPrimary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Semantics(
                      header: true,
                      child: Text(
                        'Περίληψη Επιλογών',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: context.cPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _summaryRow(Icons.calendar_month, 'Περίοδος', periodText),
                _summaryRow(
                  Icons.compare_arrows,
                  'Τύπος',
                  _movementType == 'income' ? 'Έσοδα' : 'Έξοδα',
                ),
                _summaryRow(
                  Icons.account_balance_wallet,
                  'Λογαριασμοί',
                  selectedAccountsCount == 0
                      ? 'Κανένας'
                      : '$selectedAccountsCount επιλεγμένοι',
                ),
                _summaryRow(
                  Icons.category,
                  'Κατηγορίες',
                  '$selectedCategoriesCount επιλεγμένες',
                ),
                _summaryRow(
                  Icons.subdirectory_arrow_right,
                  'Υποκατηγορίες',
                  '$selectedSubcategoriesCount επιλεγμένες',
                ),
                _summaryRow(Icons.sort, 'Ταξινόμηση', _sortBy.label),
                _summaryRow(Icons.grid_view, 'Ομαδοποίηση', _groupBy.label),
                _summaryRow(
                  Icons.comment,
                  'Σχόλια',
                  _includeComments ? 'Ναι' : 'Όχι',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _summaryRow(IconData icon, String label, String value) {
    return Semantics(
      label: '$label: $value',
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: ExcludeSemantics(
          child: Row(
            children: [
              Icon(icon, size: 16, color: context.cPrimary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '$label: $value',
                  style: TextStyle(color: context.cText2, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGenerateButton({
    required bool canGenerate,
    required VoidCallback onPressed,
  }) {
    final onPrimary = context.cOnPrimary;

    return Center(
      child: AccessibilityService.semanticMaterialButton(
        label: 'Δημιουργία αναφοράς',
        button: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: canGenerate ? context.cPrimary : Colors.grey,
            foregroundColor: canGenerate ? onPrimary : Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: canGenerate ? 4 : 0,
          ),
          icon: _isGenerating
              ? SizedBox(
                  height: 18,
                  width: 18,
                  child: ExcludeSemantics(
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        canGenerate ? onPrimary : Colors.white,
                      ),
                    ),
                  ),
                )
              : ExcludeSemantics(
                  child: Icon(
                    Icons.summarize,
                    size: 20,
                    color: canGenerate ? onPrimary : Colors.white,
                  ),
                ),
          label: Text(
            _isGenerating ? 'Δημιουργία αναφοράς...' : 'Δημιουργία Αναφοράς',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          onPressed: (canGenerate && !_isGenerating) ? onPressed : null,
        ),
      ),
    );
  }
}
