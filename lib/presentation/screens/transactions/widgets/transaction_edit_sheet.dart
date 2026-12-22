import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:family_economy/core/data/user_doc_policy.dart';
import 'package:family_economy/core/theme/ui_tokens.dart';
import 'package:family_economy/core/utils/amount_parser.dart';
import 'package:family_economy/core/utils/currency_formatter.dart';
import 'package:family_economy/core/utils/message_policy.dart';
import 'package:family_economy/core/utils/subcategory_policy.dart';
import 'package:family_economy/core/widgets/custom_currency_field.dart';
import 'package:provider/provider.dart';
import 'package:family_economy/providers/categories_provider.dart';
import 'package:family_economy/providers/accounts_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:family_economy/core/accessibility/accessibility_service.dart';

class TransactionEditResult {
  final DateTime date;
  final String? accountId;
  final String? categoryId;
  final String? subcategoryId;
  final double amountAbs;
  final String? notes;

  TransactionEditResult({
    required this.date,
    required this.accountId,
    required this.categoryId,
    required this.subcategoryId,
    required this.amountAbs,
    required this.notes,
  });
}

class TransactionEditSheet extends StatefulWidget {
  final Map<String, dynamic> tx;

  const TransactionEditSheet({super.key, required this.tx});

  static Future<TransactionEditResult?> show(
    BuildContext context, {
    required Map<String, dynamic> tx,
  }) {
    final brightness = Theme.of(context).brightness;

    // ✅ Παίρνουμε τους υπάρχοντες providers από το parent context
    final categoriesProvider = context.read<CategoriesProvider>();
    final accountsProvider = context.read<AccountsProvider>();

    return showModalBottomSheet<TransactionEditResult?>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ColorsUI.getSurface(brightness),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        // ✅ Τους “περνάμε” μέσα στο bottom sheet route
        return MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: categoriesProvider),
            ChangeNotifierProvider.value(value: accountsProvider),
          ],
          child: TransactionEditSheet(tx: tx),
        );
      },
    );
  }

  @override
  State<TransactionEditSheet> createState() => _TransactionEditSheetState();
}

class _TransactionEditSheetState extends State<TransactionEditSheet> {
  late DateTime _date;
  String? _accountId;
  String? _categoryId;
  String? _subcategoryId;
  bool _creatingDefault = false;

  // E112: inline validation μέσα στο sheet — το SnackBar του root Scaffold
  // κρύβεται πίσω από το full-height bottom sheet.
  String? _amountError;
  String? _categoryError;
  String? _subcategoryError;

  String? get _formError =>
      _amountError ?? _categoryError ?? _subcategoryError;

  late TextEditingController _amountController;
  late TextEditingController _notesController; // ✅ ΝΕΟ


  @override
  void initState() {
    super.initState();
    final tx = widget.tx;

    final ts = tx['date'];
    _date = ts is Timestamp ? ts.toDate() : DateTime.now();

    _accountId = tx['account_id'] as String?;
    _categoryId = _normalizeId(tx['category_id'] as String?);
    _subcategoryId = _normalizeId(tx['subcategory_id'] as String?);

    final amount = parseStoredAmount(tx['amount'])?.abs() ?? 0.0;
    _amountController = TextEditingController(
      text: CurrencyFormatter.formatForInput(amount),
    );

    final notes = (tx['notes'] as String?)?.trim();
    _notesController = TextEditingController(text: notes ?? '');

    AccessibilityService.announceAfterFirstFrame(
      context,
      'Επεξεργασία Κίνησης. Τροποποιήστε τα στοιχεία και πατήστε Αποθήκευση.',
    );
  }

  static String? _normalizeId(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose(); // ✅ ΝΕΟ
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;

    final categoriesProvider = context.watch<CategoriesProvider>();
    final accountsProvider = context.watch<AccountsProvider>();

    // ✅ transaction_type: "expense" ή "income" (για μεταφορά το αφήνουμε όπως είναι)
    final txType = (widget.tx['transaction_type'] as String?) ?? 'expense';
    final isTransfer = txType == 'transfer';

    // ✅ Μόνο κατηγορίες του τύπου της κίνησης
    final categories = isTransfer
        ? categoriesProvider.getCategoriesByType(
            'expense',
          ) // δεν θα χρησιμοποιηθεί, απλά για να μην είναι null
        : categoriesProvider.getCategoriesByType(txType);

    // AUD-061/AUD-049: κράτα τα raw ids ακόμη κι αν η κατηγορία/υποκατηγορία
    // δεν είναι πλέον ενεργή· το dropdown παίρνει synthetic item.
    final categoryIsActive = _categoryId != null &&
        categories.any((c) => c.uuid == _categoryId);
    final categoryItems = <DropdownMenuItem<String>>[
      ...categories.map(
        (c) => DropdownMenuItem(value: c.uuid, child: Text(c.name)),
      ),
      if (_categoryId != null && !categoryIsActive)
        DropdownMenuItem(
          value: _categoryId!,
          child: const Text('(Διαγραμμένη κατηγορία)'),
        ),
    ];

    // ✅ Υποκατηγορίες μόνο για την επιλεγμένη κατηγορία
    final subcategories = _categoryId == null
        ? const <SubcategoryModel>[]
        : categoriesProvider.getSubcategoriesForCategory(_categoryId!);
    final subcategoryItems = <DropdownMenuItem<String>>[
      ...subcategories.map(
        (s) => DropdownMenuItem(value: s.uuid, child: Text(s.name)),
      ),
      if (_subcategoryId != null &&
          !subcategories.any((s) => s.uuid == _subcategoryId))
        DropdownMenuItem(
          value: _subcategoryId!,
          child: const Text('(Διαγραμμένη υποκατηγορία)'),
        ),
    ];

    final subcategoriesLoaded = categoryIsActive &&
        categoriesProvider.hasSubcategoriesLoadedFor(_categoryId!);
    final showSubcategoryLoading =
        !isTransfer && categoryIsActive && !subcategoriesLoaded;
    final showDefaultAction = !isTransfer &&
        categoryIsActive &&
        subcategoriesLoaded &&
        subcategories.isEmpty &&
        _subcategoryId == null;

    // E16/E26: κρατά τον λογαριασμό της κίνησης ακόμη κι αν έχει
    // αρχειοθετηθεί, ώστε το dropdown να μην έχει orphan `initialValue`.
    final activeAccounts = accountsProvider.accounts;
    final selectedAccount =
        _accountId != null && !activeAccounts.any((a) => a.uuid == _accountId)
        ? accountsProvider.getAccountByUuid(_accountId!)
        : null;
    final accounts = <AccountModel>[
      ...activeAccounts,
      ?selectedAccount,
    ];

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: 16 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // handle
            // handle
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

            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      'Επεξεργασία Κίνησης',
                      style: TypographyUI.titleMedium(brightness),
                    ),
                  ),
                ),
                AccessibilityService.semanticIconButton(
                  label: 'Κλείσιμο',
                  button: IconButton(
                    tooltip: 'Κλείσιμο',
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

            // Date
            _fieldCard(
              brightness,
              title: 'Ημερομηνία',
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${_date.day}/${_date.month}/${_date.year}',
                      style: TypographyUI.bodyMedium(brightness),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () async {
                      final now = DateTime.now();
                      final today = DateTime(now.year, now.month, now.day);
                      // Παλιές κινήσεις με μελλοντική ημερομηνία: το
                      // initialDate δεν επιτρέπεται να ξεπερνά το lastDate.
                      final initialDate = _date.isAfter(today) ? today : _date;
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: initialDate,
                        firstDate: DateTime(2000),
                        lastDate: today,
                      );
                      if (picked != null) setState(() => _date = picked);
                    },
                    icon: const ExcludeSemantics(
                      child: Icon(Icons.date_range),
                    ),
                    label: const Text('Αλλαγή'),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Account
            _fieldCard(
              brightness,
              title: 'Λογαριασμός',
              child: DropdownButtonFormField<String>(
                initialValue: _accountId,
                items: accounts
                    .map(
                      (a) =>
                          DropdownMenuItem(value: a.uuid, child: Text(a.name)),
                    )
                    .toList(),
                onChanged: isTransfer
                    ? null
                    : (v) => setState(() => _accountId = v),
                decoration: const InputDecoration(border: OutlineInputBorder()),
              ),
            ),

            const SizedBox(height: 12),

            if (!isTransfer) ...[
              // ✅ Category
              _fieldCard(
                brightness,
                title: 'Κατηγορία',
                child: DropdownButtonFormField<String>(
                  initialValue: _categoryId,
                  items: categoryItems,
                  hint: const Text('Επιλέξτε κατηγορία'),
                  onChanged: (v) {
                    setState(() {
                      _categoryId = v;
                      _subcategoryId = null;
                      _categoryError = null;
                      _subcategoryError = null;
                    });
                  },
                  decoration: InputDecoration(
                    border: const OutlineInputBorder(),
                    errorText: _categoryError,
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // ✅ Subcategory
              _fieldCard(
                brightness,
                title: 'Υποκατηγορία',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DropdownButtonFormField<String>(
                      key: ValueKey<String>(
                        'subcategory-${_categoryId ?? ''}-'
                        '${_subcategoryId ?? ''}',
                      ),
                      initialValue: _subcategoryId,
                      items: subcategoryItems,
                      hint: const Text('Επιλέξτε υποκατηγορία'),
                      onChanged:
                          (_categoryId == null || subcategoryItems.isEmpty)
                          ? null
                          : (v) => setState(() {
                              _subcategoryId = v;
                              _subcategoryError = null;
                            }),
                      decoration: InputDecoration(
                        border: const OutlineInputBorder(),
                        errorText: _subcategoryError,
                      ),
                    ),
                    if (showSubcategoryLoading)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          'Φόρτωση υποκατηγοριών...',
                          style: TypographyUI.bodySmall(brightness),
                        ),
                      ),
                    if (showDefaultAction)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: _creatingDefault
                              ? null
                              : () => _createDefaultSubcategory(txType),
                          icon: _creatingDefault
                              ? const ExcludeSemantics(
                                  child: SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                )
                              : const Icon(Icons.add_circle_outline),
                          label: const Text(
                            SubcategoryPolicy.defaultSubcategoryName,
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 12),
            ],

            // Amount
            _fieldCard(
              brightness,
              title: 'Ποσό',
              child: CustomCurrencyField(
                controller: _amountController,
                label: null,
                hint: '0,00',
                policy: AmountFieldPolicy.moneyRequired,
                textInputAction: TextInputAction.done,
                externalErrorText: _amountError,
                onChanged: (_) {
                  if (_amountError != null) {
                    setState(() => _amountError = null);
                  }
                },
              ),
            ),

            const SizedBox(height: 12),

            _fieldCard(
              brightness,
              title: 'Παρατηρήσεις',
              child: TextField(
                controller: _notesController,
                minLines: 2,
                maxLines: 4,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(
                    FieldLimits.transactionNotes,
                  ),
                ],
                textInputAction: TextInputAction.newline,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: 'Γράψε παρατηρήσεις...',
                ),
              ),
            ),

            const SizedBox(height: 12),

            if (_formError != null) ...[
              Semantics(
                liveRegion: true,
                label: _formError,
                child: ExcludeSemantics(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: ColorsUI.getError(
                        brightness,
                      ).withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: ColorsUI.getError(brightness),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.error_outline,
                          size: 20,
                          color: ColorsUI.getError(brightness),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _formError!,
                            style: TypographyUI.bodySmall(brightness).copyWith(
                              color: ColorsUI.getError(brightness),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],

            AccessibilityService.semanticMaterialButton(
              label: 'Αποθήκευση κίνησης',
              button: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 48),
                  backgroundColor: ColorsUI.getSuccess(brightness),
                  foregroundColor: ColorsUI.getOnPrimary(brightness),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () {
                  final parsed = validateAmountInput(
                    _amountController.text,
                    AmountFieldPolicy.moneyRequired,
                  );
                  if (parsed is! AmountValid) {
                    setState(() {
                      _amountError = MessagePolicy.amountError(
                        parsed,
                        AmountFieldPolicy.moneyRequired,
                      );
                      _categoryError = null;
                      _subcategoryError = null;
                    });
                    return;
                  }

                  // AUD-061: καμία αποθήκευση χωρίς πραγματική υποκατηγορία
                  // (ισχύει και για παλιές κινήσεις με null).
                  if (!isTransfer) {
                    if (_categoryId == null) {
                      setState(() {
                        _amountError = null;
                        _categoryError = 'Παρακαλώ επιλέξτε κατηγορία';
                        _subcategoryError = null;
                      });
                      return;
                    }
                    if (_subcategoryId == null) {
                      setState(() {
                        _amountError = null;
                        _categoryError = null;
                        _subcategoryError =
                            'Παρακαλώ επιλέξτε υποκατηγορία';
                      });
                      return;
                    }
                  }

                  Navigator.pop(
                    context,
                    TransactionEditResult(
                      date: _date,
                      accountId: _accountId,
                      categoryId: _categoryId,
                      subcategoryId: _subcategoryId,
                      amountAbs: parsed.value.abs(),
                      notes: _notesController.text.trim().isEmpty
                          ? null
                          : _notesController.text.trim(),
                    ),
                  );
                },
                icon: const ExcludeSemantics(
                  child: Icon(Icons.save),
                ),
                label: const Text('Αποθήκευση'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _createDefaultSubcategory(String txType) async {
    final categoryId = _categoryId;
    if (categoryId == null || _creatingDefault) return;

    setState(() => _creatingDefault = true);
    final result = await context
        .read<CategoriesProvider>()
        .ensureDefaultSubcategory(
          categoryUuid: categoryId,
          transactionType: txType,
        );
    if (!mounted) return;

    final model = result.model;
    setState(() {
      _creatingDefault = false;
      if (model != null) {
        _subcategoryId = model.uuid;
        _subcategoryError = null;
      } else {
        _subcategoryError = result.outcome == DefaultSubcategoryOutcome.denied
            ? MessagePolicy.writeDenied
            : MessagePolicy.actionError('δημιουργίας υποκατηγορίας');
      }
    });
  }

  Widget _fieldCard(
      Brightness brightness, {
        required String title,
        required Widget child,
      }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ColorsUI.getCard(brightness),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ColorsUI.getBorder(brightness)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Text(title, style: TypographyUI.labelLarge(brightness)),
          ),
          const SizedBox(height: 8),
          Semantics(
            label: title,
            child: child,
          ),
        ],
      ),
    );
  }
}
