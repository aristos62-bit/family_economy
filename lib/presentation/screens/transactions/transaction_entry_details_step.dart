// ============================================================
// FILE: transaction_entry_details_step.dart
// PART 1 OF 3 (Lines 1-316)
// Ρόλος: Categories, Subcategories, Details & Save
// VERSION: Firebase Migration - Fixed
// ============================================================

import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:family_economy/core/data/user_doc_policy.dart';
import 'package:family_economy/core/services/offline_transaction_journal_service.dart';
import 'package:family_economy/core/services/offline_transaction_reconciler.dart';
import 'package:family_economy/core/utils/offline_transaction_journal.dart';
import 'package:family_economy/core/utils/transaction_reference_policy.dart';
import 'package:family_economy/presentation/screens/transactions/transaction_entry_state.dart';
import 'package:family_economy/core/theme/ui_tokens.dart';
import 'package:family_economy/core/accessibility/accessibility_service.dart';
import 'package:family_economy/core/messaging/app_messenger.dart';
import 'package:family_economy/core/utils/amount_parser.dart';
import 'package:family_economy/core/utils/icon_mapper.dart';
import 'package:family_economy/core/utils/currency_formatter.dart';
import 'package:family_economy/providers/categories_provider.dart';
import 'package:family_economy/core/session/session_scope.dart';
import 'package:family_economy/core/widgets/custom_text_field.dart';
import 'package:family_economy/core/utils/debug_config.dart';
import 'package:family_economy/core/utils/message_policy.dart';
import 'package:family_economy/core/utils/subcategory_policy.dart';
import 'package:family_economy/core/utils/write_outcome.dart';
import 'package:family_economy/services/scheduled_transactions_service.dart';
import 'package:family_economy/core/services/transactions_actions_service.dart';
import 'package:family_economy/providers/accounts_provider.dart';
import 'package:family_economy/core/widgets/custom_currency_field.dart';
import 'package:family_economy/core/widgets/tag_selector_widget.dart';

class TransactionEntryDetailsStep extends StatelessWidget {
  final List<CategoryModel> categories;
  final CategoriesProvider categoriesProvider;

  const TransactionEntryDetailsStep({
    super.key,
    required this.categories,
    required this.categoriesProvider,
  });

  @override
  Widget build(BuildContext context) {
    final state = context.watch<TransactionEntryState>();

    // ============================================================
    // TRANSFER → ΔΕΝ ΕΧΕΙ CATEGORIES / SUBCATEGORIES
    // ============================================================
    if (state.isTransfer && state.currentStep == EntryStep.details) {
      return const _TransferDetails();
    }

    // ============================================================
    // INCOME / EXPENSE FLOW
    // ============================================================

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ========================================================
        // STEP: CATEGORY
        // ========================================================
        if (state.currentStep == EntryStep.category)
          _CategoryGrid(categories: categories),

        // ========================================================
        // STEP: SUBCATEGORY
        // ========================================================
        if (state.currentStep == EntryStep.subcategory &&
            state.selectedCategoryUuid != null)
          _SubcategoryGrid(
            categoryUuid: state.selectedCategoryUuid!,
            categoriesProvider: categoriesProvider,
            actualCategoryType: state.isIncome ? 'income' : 'expense',
          ),

        // ========================================================
        // STEP: DETAILS
        // ========================================================
        if (state.currentStep == EntryStep.details && state.canEnterDetails)
          const _IncomeExpenseDetails(),
      ],
    );
  }
}

// ============================================================
// CATEGORY GRID
// ============================================================

class _CategoryGrid extends StatelessWidget {
  final List<CategoryModel> categories;

  const _CategoryGrid({required this.categories});

  @override
  Widget build(BuildContext context) {
    final state = context.read<TransactionEntryState>();
    final brightness = Theme.of(context).brightness;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        Semantics(
          header: true,
          child: Text(
            'Επίλεξε κατηγορία',
            style: TypographyUI.titleMedium(brightness),
          ),
        ),
        const SizedBox(height: 12),

        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: categories.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: _getCrossAxisCount(context),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.92,
          ),
          itemBuilder: (context, index) {
            final category = categories[index];
            final String uuid = category.uuid;
            final String name = category.name;
            final int? iconIndex = category.iconIndex;
            final String type = category.type;

            return AccessibilityService.accessibleButton(
              label: name,
              hint: 'Επιλογή κατηγορίας',
              onPressed: () {
                state.selectCategory(uuid, name);
                AccessibilityService.announcePolite('Επιλέχθηκε $name');
              },
              child: _SelectableTile(
                name: name,
                iconPath: IconMapper.getIconPath(
                  'category',
                  iconIndex,
                  categoryType: type,
                ),
                onTap: () {
                  state.selectCategory(uuid, name);
                  AccessibilityService.announcePolite('Επιλέχθηκε $name');
                },
              ),
            );
          },
        ),

        const SizedBox(height: 8),
      ],
    );
  }

  int _getCrossAxisCount(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width > 900) return 5;
    if (width > 600) return 4;
    return 3;
  }
}

// ============================================================
// SUBCATEGORY GRID
// ============================================================

class _SubcategoryGrid extends StatefulWidget {
  final String categoryUuid;
  final CategoriesProvider categoriesProvider;
  final String actualCategoryType;

  const _SubcategoryGrid({
    required this.categoryUuid,
    required this.categoriesProvider,
    required this.actualCategoryType,
  });

  @override
  State<_SubcategoryGrid> createState() => _SubcategoryGridState();
}

class _SubcategoryGridState extends State<_SubcategoryGrid> {
  bool _creatingDefault = false;

  @override
  Widget build(BuildContext context) {
    final state = context.read<TransactionEntryState>();
    final brightness = Theme.of(context).brightness;

    final subcategories = widget.categoriesProvider
        .getSubcategoriesForCategory(widget.categoryUuid);
    final loaded = widget.categoriesProvider.hasSubcategoriesLoadedFor(
      widget.categoryUuid,
    );
    final showDefaultTile = SubcategoryPolicy.shouldOfferDefaultTile(
      loaded: loaded,
      activeCount: subcategories.length,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),

        Semantics(
          header: true,
          child: Text(
            'Επίλεξε υποκατηγορία',
            style: TypographyUI.titleMedium(brightness),
          ),
        ),

        const SizedBox(height: 12),

        if (!loaded)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: Semantics(
                liveRegion: true,
                label: 'Φόρτωση υποκατηγοριών. Παρακαλώ περιμένετε.',
                child: const ExcludeSemantics(
                  child: CircularProgressIndicator(),
                ),
              ),
            ),
          )
        else if (showDefaultTile)
          _DefaultSubcategoryTile(
            name: SubcategoryPolicy.defaultSubcategoryName,
            busy: _creatingDefault,
            onTap: _createDefault,
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: subcategories.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: _getCrossAxisCount(context),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.92,
            ),
            itemBuilder: (context, index) {
              final subcategory = subcategories[index];
              final String uuid = subcategory.uuid;
              final String name = subcategory.name;
              final int? iconIndex = subcategory.iconIndex;

              return AccessibilityService.accessibleButton(
                label: name,
                hint: 'Επιλογή υποκατηγορίας',
                onPressed: () {
                  state.selectSubcategory(uuid, name);
                  AccessibilityService.announcePolite('Επιλέχθηκε $name');
                },
                child: _SelectableTile(
                  name: name,
                  iconPath: IconMapper.getIconPath(
                    'subcategory',
                    iconIndex,
                    categoryType: widget.actualCategoryType,
                  ),
                  onTap: () {
                    state.selectSubcategory(uuid, name);
                    AccessibilityService.announcePolite('Επιλέχθηκε $name');
                  },
                ),
              );
            },
          ),

        const SizedBox(height: 8),
      ],
    );
  }

  Future<void> _createDefault() async {
    if (_creatingDefault) return;

    setState(() => _creatingDefault = true);
    final result = await widget.categoriesProvider.ensureDefaultSubcategory(
      categoryUuid: widget.categoryUuid,
      transactionType: widget.actualCategoryType,
    );
    if (!mounted) return;
    setState(() => _creatingDefault = false);

    final model = result.model;
    if (model != null) {
      context.read<TransactionEntryState>().selectSubcategory(
        model.uuid,
        model.name,
      );
      AccessibilityService.announcePolite('Επιλέχθηκε ${model.name}');
      return;
    }

    AppMessenger.error(
      context,
      result.outcome == DefaultSubcategoryOutcome.denied
          ? MessagePolicy.writeDenied
          : MessagePolicy.actionError('δημιουργίας υποκατηγορίας'),
    );
  }

  int _getCrossAxisCount(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width > 900) return 5;
    if (width > 600) return 4;
    return 3;
  }
}

/// Πλακίδιο δημιουργίας πραγματικής default υποκατηγορίας (AUD-061).
class _DefaultSubcategoryTile extends StatelessWidget {
  final String name;
  final bool busy;
  final VoidCallback onTap;

  const _DefaultSubcategoryTile({
    required this.name,
    required this.busy,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;

    return AccessibilityService.accessibleButton(
      label: name,
      hint: 'Δημιουργία και επιλογή default υποκατηγορίας',
      onPressed: busy ? null : onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: ColorsUI.getSurface(brightness),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: ColorsUI.getBorder(brightness)),
        ),
        child: Row(
          children: [
            if (busy)
              const ExcludeSemantics(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            else
              ExcludeSemantics(
                child: Icon(
                  Icons.add_circle_outline,
                  color: ColorsUI.getPrimary(brightness),
                ),
              ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                name,
                style: TypographyUI.bodyMedium(brightness),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// INCOME/EXPENSE DETAILS
// ============================================================

class _IncomeExpenseDetails extends StatelessWidget {
  const _IncomeExpenseDetails();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        const _AccountBalanceCard(),
        const SizedBox(height: 12),
        const _DateSelector(),
        const SizedBox(height: 16),
        const _AmountField(),
        const SizedBox(height: 16),
        const _NotesField(),
        const SizedBox(height: 16),
        const _TagsSection(),
        const SizedBox(height: 24),
        const _SaveButton(),
        const SizedBox(height: 24),
      ],
    );
  }
}

// ============================================================
// TRANSFER DETAILS
// ============================================================

class _TransferDetails extends StatelessWidget {
  const _TransferDetails();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        const _AccountBalanceCard(),
        const SizedBox(height: 12),
        const _DateSelector(),
        const SizedBox(height: 16),
        const _AmountField(),
        const SizedBox(height: 16),
        const _NotesField(),
        const SizedBox(height: 16),
        const _TagsSection(),
        const SizedBox(height: 24),
        const _SaveButton(),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _AccountBalanceCard extends StatelessWidget {
  const _AccountBalanceCard();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<TransactionEntryState>();
    final accountsProvider = context.watch<AccountsProvider>();
    final brightness = Theme.of(context).brightness;

    final accountUuid = state.selectedAccountUuid;
    final account = (accountUuid == null)
        ? null
        : accountsProvider.getAccountByUuid(accountUuid);

    // Αν δεν έχει επιλεγεί ακόμα account ή δεν βρέθηκε, μην δείχνεις τίποτα
    if (account == null) return const SizedBox.shrink();

    final balance = account.currentBalance;

    return Semantics(
      label:
          'Υπόλοιπο λογαριασμού ${account.name}: ${CurrencyFormatter.format(balance)}',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: ColorsUI.getSurface(brightness),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: ColorsUI.getBorder(brightness)),
          ),
          child: Row(
            children: [
              Icon(
                Icons.account_balance_wallet_rounded,
                color: ColorsUI.getPrimary(brightness),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Υπόλοιπο λογαριασμού',
                      style: TypographyUI.labelLarge(brightness),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      CurrencyFormatter.format(balance),
                      style: TypographyUI.titleMedium(brightness),
                    ),
                  ],
                ),
              ),
              Text(
                account.name,
                style: TypographyUI.bodySmall(brightness),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// DATE SELECTOR
// ============================================================

class _DateSelector extends StatelessWidget {
  const _DateSelector();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<TransactionEntryState>();
    final brightness = Theme.of(context).brightness;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: Text('Ημερομηνία', style: TypographyUI.labelLarge(brightness)),
        ),
        const SizedBox(height: 8),
        Semantics(
          button: true,
          label:
              'Ημερομηνία: ${state.selectedDate.day}/${state.selectedDate.month}/${state.selectedDate.year}. Πατήστε για αλλαγή.',
          child: InkWell(
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: state.selectedDate,
                firstDate: DateTime(2000),
                lastDate: DateTime(2100),
                locale: const Locale('el', 'GR'),
              );

              if (picked != null) {
                state.selectedDate = picked;
                AccessibilityService.announcePolite(
                  'Επιλέχθηκε ημερομηνία: ${picked.day}/${picked.month}/${picked.year}',
                );
              }
            },
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: ColorsUI.getInputFill(brightness),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: ColorsUI.getInputBorder(brightness)),
              ),
              child: Row(
                children: [
                  ExcludeSemantics(
                    child: Icon(
                      Icons.calendar_today,
                      color: ColorsUI.getPrimary(brightness),
                    ),
                  ),
                  const SizedBox(width: 12),
                  ExcludeSemantics(
                    child: Text(
                      '${state.selectedDate.day}/${state.selectedDate.month}/${state.selectedDate.year}',
                      style: TypographyUI.bodyMedium(brightness),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
// ✂️ PART 2 OF 3 (Lines 317-632)
// Continue from PART 1 - paste this directly below PART 1

// ============================================================
// AMOUNT FIELD
// ============================================================
class _AmountField extends StatefulWidget {
  const _AmountField();

  @override
  State<_AmountField> createState() => _AmountFieldState();
}

class _AmountFieldState extends State<_AmountField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<TransactionEntryState>();
    final brightness = Theme.of(context).brightness;

    // ✅ Sync UI όταν γίνει resetAll (κενό state, όχι απλώς null τιμή)
    if (state.amountText.isEmpty && _controller.text.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _controller.clear();
      });
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Ποσό', style: TypographyUI.labelLarge(brightness)),
        const SizedBox(height: 8),

        CustomCurrencyField(
          controller: _controller,
          label: null,
          hint: '0,00',
          policy: AmountFieldPolicy.moneyRequired,

          // ✅ Το state κρατά και το κείμενο και την τριπλή κατάσταση
          onResult: (result) {
            state.setAmountInput(_controller.text, result);
          },

          textInputAction: TextInputAction.done,
        ),
      ],
    );
  }
}

// ============================================================
// NOTES FIELD
// ============================================================

class _NotesField extends StatefulWidget {
  const _NotesField();

  @override
  State<_NotesField> createState() => _NotesFieldState();
}

class _NotesFieldState extends State<_NotesField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<TransactionEntryState>();

    // ✅ Αν έγινε resetAll (notes=null), άδειασε οπτικά το πεδίο
    if (state.notes == null && _controller.text.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _controller.clear();
      });
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        CustomTextField(
          controller: _controller,
          label: 'Προσθέστε σημειώσεις',
          maxLines: 3,
          inputFormatters: [
            LengthLimitingTextInputFormatter(FieldLimits.transactionNotes),
          ],
          onChanged: (value) {
            state.notes = value.trim().isEmpty ? null : value.trim();
          },
        ),
      ],
    );
  }
}

// ============================================================
// SAVE BUTTON
// ============================================================

class _SaveButton extends StatefulWidget {
  const _SaveButton();

  @override
  State<_SaveButton> createState() => _SaveButtonState();
}

class _SaveButtonState extends State<_SaveButton> {
  bool _isSaving = false;

  @override
  Widget build(BuildContext context) {
    final state = context.read<TransactionEntryState>();

    return SizedBox(
      width: double.infinity,
      child: Semantics(
        button: true,
        label: 'Αποθήκευση κίνησης',
        child: ElevatedButton(
          onPressed: _isSaving
              ? null
              : () async {
                  if (_isSaving) return;
                  FocusScope.of(context).unfocus();
                  // ============================================================
                  // VALIDATION
                  // ============================================================
                  final amountCheck = validateAmountInput(
                    state.amountText,
                    AmountFieldPolicy.moneyRequired,
                  );
                  if (amountCheck is! AmountValid) {
                    AppMessenger.error(
                      context,
                      MessagePolicy.amountError(
                        amountCheck,
                        AmountFieldPolicy.moneyRequired,
                      ),
                    );
                    return;
                  }

                  // ✅ Validation για required επιλογές
                  if (state.isTransfer &&
                      state.selectedTargetAccountUuid == null) {
                    AppMessenger.error(
                      context,
                      'Παρακαλώ επιλέξτε λογαριασμό προορισμού',
                    );
                    return;
                  }

                  if (!state.isTransfer && state.selectedCategoryUuid == null) {
                    AppMessenger.error(context, 'Παρακαλώ επιλέξτε κατηγορία');
                    return;
                  }

                  // AUD-061: καμία νέα κίνηση χωρίς πραγματική υποκατηγορία.
                  if (!state.isTransfer &&
                      state.selectedSubcategoryUuid == null) {
                    AppMessenger.error(
                      context,
                      'Παρακαλώ επιλέξτε υποκατηγορία',
                    );
                    return;
                  }

                  // E120: έλεγχος ύπαρξης/ενεργότητας αναφορών πριν την εγγραφή.
                  final categoriesProvider =
                      context.read<CategoriesProvider>();
                  final referenceCheck = state.isTransfer
                      ? const TransactionReferenceCheck(
                          TransactionReferenceStatus.ok,
                        )
                      : categoriesProvider.checkReferences(
                          categoryUuid: state.selectedCategoryUuid,
                          subcategoryUuid: state.selectedSubcategoryUuid,
                        );
                  if (referenceCheck.isBlocked) {
                    AppMessenger.error(context, referenceCheck.userMessage);
                    return;
                  }
                  // ✅ SNAPSHOT values BEFORE dialog
                  final isTransferSnap = state.isTransfer;
                  final isIncomeSnap = state.isIncome;
                  final userIdSnap = context.session.userId;
                  final currencySnap = context.session.defaultCurrency;
                  final accountUuidSnap = state.selectedAccountUuid!;
                  final targetAccountUuidSnap = state.selectedTargetAccountUuid;
                  final categoryUuidSnap = state.selectedCategoryUuid;
                  final subcategoryUuidSnap = state.selectedSubcategoryUuid;
                  final amountSnap = amountCheck.value;
                  final dateSnap = state.selectedDate;
                  // Ημερομηνία άμεσης αποθήκευσης: ποτέ μελλοντική.
                  var saveDate = dateSnap;
                  final notesSnap = state.notes;
                  final tagIdsSnap = List<String>.from(state.selectedTagIds);

                  // ============================================================
                  // GET DATA
                  // ============================================================
                  final now = DateTime.now();
                  final today = DateTime(now.year, now.month, now.day);
                  final selectedDay = DateTime(
                    state.selectedDate.year,
                    state.selectedDate.month,
                    state.selectedDate.day,
                  );

                  setState(() => _isSaving = true);
                  try {
                    // ✅ Future date handling - ΔΙΟΡΘΩΜΕΝΟΣ
                    if (selectedDay.isAfter(today)) {
                      DebugConfig.print(
                        '📅 Future date detected - showing schedule dialog',
                      );

                      final scheduleChoice =
                          await _showScheduleTransactionDialog(
                            context,
                            state.selectedDate,
                            state.isIncome
                                ? 'income'
                                : state.isExpense
                                ? 'expense'
                                : 'transfer',
                            amountSnap,
                          );

                      DebugConfig.print('👉 Schedule choice: $scheduleChoice');

                      // ✅ ΔΙΟΡΘΩΣΗ: User cancelled
                      if (scheduleChoice == null) {
                        DebugConfig.print(
                          '❌ User cancelled - resetting immediately',
                        );
                        if (!context.mounted) return;

                        state.resetAll();
                        AccessibilityService.announcePolite(
                          'Η εισαγωγή ακυρώθηκε',
                        );
                        return;
                      }

                      // ✅ ΔΙΟΡΘΩΣΗ: Scheduled transaction
                      if (scheduleChoice == ScheduleChoice.scheduled) {
                        if (!context.mounted) return;
                        DebugConfig.print('📅 Scheduling...');

                        // E120: journal πριν την εγγραφή — μόνο για κινήσεις
                        // με αναφορές (όχι μεταφορές).
                        final journal =
                            OfflineTransactionJournalService.instance;
                        final scheduledUuid = isTransferSnap
                            ? null
                            : const Uuid().v4();
                        if (scheduledUuid != null) {
                          await journal.add(
                            uid: userIdSnap,
                            txId: scheduledUuid,
                            kind: OfflineTransactionJournalKind.scheduledCreate,
                            categoryId: categoryUuidSnap,
                            subcategoryId: subcategoryUuidSnap,
                          );
                          if (!context.mounted) {
                            await journal.remove(
                              uid: userIdSnap,
                              txId: scheduledUuid,
                              kind:
                                  OfflineTransactionJournalKind.scheduledCreate,
                            );
                            return;
                          }
                        }

                        final outcome = await awaitWriteOutcome(
                          _saveScheduledTransaction(
                            context: context,
                            userId: userIdSnap,
                            isTransfer: isTransferSnap,
                            isIncome: isIncomeSnap,
                            accountUuid: accountUuidSnap,
                            targetAccountUuid: targetAccountUuidSnap,
                            categoryUuid: categoryUuidSnap,
                            subcategoryUuid: subcategoryUuidSnap,
                            amount: amountSnap,
                            date: dateSnap,
                            notes: notesSnap,
                            currency: currencySnap,
                            tagIds: tagIdsSnap,
                            transactionUuid: scheduledUuid,
                          ),
                          onLateError: (error) {
                            final code = error is FirebaseException
                                ? error.code
                                : null;
                            DebugConfig.print(
                              'queued late error kind=scheduledCreate '
                              'code=${code ?? 'none'}',
                            );
                            unawaited(
                              OfflineTransactionReconciler.instance.reconcile(
                                userIdSnap,
                              ),
                            );
                          },
                        );

                        if (scheduledUuid != null &&
                            outcome != WriteOutcome.queued) {
                          await journal.remove(
                            uid: userIdSnap,
                            txId: scheduledUuid,
                            kind: OfflineTransactionJournalKind.scheduledCreate,
                          );
                        }

                        if (!mounted) return;
                        _showOutcomeMessage(
                          outcome,
                          successText:
                              'Η κίνηση προγραμματίστηκε για '
                              '${dateSnap.day}/${dateSnap.month}/${dateSnap.year}',
                          needsVerification: referenceCheck.needsVerification,
                        );
                        if (outcome == WriteOutcome.confirmed ||
                            outcome == WriteOutcome.queued) {
                          state.resetAll();
                        }
                        return;
                      }

                      // scheduleChoice == ScheduleChoice.immediate
                      // Άμεση = η κίνηση γίνεται τώρα.
                      saveDate = DateTime.now();
                      DebugConfig.print(
                        '⚡ Immediate save: $dateSnap → $saveDate',
                      );

                    }

                    // ============================================================
                    // ✅ AWAIT OUTCOME (AUD-021)
                    // ============================================================
                    DebugConfig.print('💾 Saving immediate transaction...');
                    if (!context.mounted) return;

                    final type = isTransferSnap
                        ? 'transfer'
                        : (isIncomeSnap ? 'income' : 'expense');

                    // AUD-023: φρέσκια ανάγνωση πριν το batch· offline → επιτρέπεται.
                    final service = TransactionsActionsService();
                    final balanceCheck =
                        await service.checkBalanceBeforeWrite(
                          userId: userIdSnap,
                          transactionType: type,
                          amountAbs: amountSnap.abs(),
                          accountUuid: accountUuidSnap,
                        );
                    if (!context.mounted) return;
                    if (balanceCheck == BalanceCheckResult.insufficient) {
                      AppMessenger.error(context, 'Το υπόλοιπο δεν επαρκεί');
                      return;
                    }

                    // E120: journal πριν την εγγραφή (μόνο income/expense).
                    final transactionUuidSnap = isTransferSnap
                        ? null
                        : const Uuid().v4();
                    if (transactionUuidSnap != null) {
                      await OfflineTransactionJournalService.instance.add(
                        uid: userIdSnap,
                        txId: transactionUuidSnap,
                        kind: OfflineTransactionJournalKind.create,
                        categoryId: categoryUuidSnap,
                        subcategoryId: subcategoryUuidSnap,
                      );
                    }

                    final outcome = await awaitWriteOutcome(
                      service.create(
                        userId: userIdSnap,
                        transactionType: type,
                        date: saveDate,
                        amountAbs: amountSnap.abs(),
                        currency: currencySnap,
                        accountUuid: accountUuidSnap,
                        targetAccountUuid: targetAccountUuidSnap,
                        categoryUuid: categoryUuidSnap,
                        subcategoryUuid: subcategoryUuidSnap,
                        notes: notesSnap,
                        tagIds: tagIdsSnap,
                        transactionUuid: transactionUuidSnap,
                      ),
                      onLateError: (error) {
                        final code = error is FirebaseException
                            ? error.code
                            : null;
                        DebugConfig.print(
                          'queued late error kind=create '
                          'code=${code ?? 'none'}',
                        );
                        unawaited(
                          OfflineTransactionReconciler.instance.reconcile(
                            userIdSnap,
                          ),
                        );
                      },
                    );

                    if (transactionUuidSnap != null &&
                        outcome != WriteOutcome.queued) {
                      await OfflineTransactionJournalService.instance.remove(
                        uid: userIdSnap,
                        txId: transactionUuidSnap,
                        kind: OfflineTransactionJournalKind.create,
                      );
                    }

                    if (!mounted) return;
                    _showOutcomeMessage(
                      outcome,
                      successText: saveDate == dateSnap
                          ? 'Η κίνηση αποθηκεύτηκε'
                          : 'Η κίνηση αποθηκεύτηκε με σημερινή ημερομηνία '
                                '${saveDate.day}/${saveDate.month}/${saveDate.year}',
                      needsVerification: referenceCheck.needsVerification,
                    );
                    if (outcome == WriteOutcome.confirmed ||
                        outcome == WriteOutcome.queued) {
                      state.resetAll();
                    }
                  } finally {
                    if (mounted) {
                      setState(() => _isSaving = false);
                    }
                  }
                },

          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: _isSaving
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ExcludeSemantics(
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Theme.of(context).colorScheme.onPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      'Αποθήκευση...',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                )
              : const Text(
                  'Αποθήκευση',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
        ),
      ),
    );
  }

  void _showOutcomeMessage(
    WriteOutcome outcome, {
    required String successText,
    bool needsVerification = false,
  }) {
    switch (outcome) {
      case WriteOutcome.confirmed:
        AppMessenger.success(context, successText);
        break;
      case WriteOutcome.queued:
        final text = MessagePolicy.queuedMessage(
          isWeb: kIsWeb,
          verification: needsVerification,
        );
        if (kIsWeb) {
          AppMessenger.warning(
            context,
            text,
            duration: MessagePolicy.queuedWebWarningDuration,
          );
        } else {
          AppMessenger.info(context, text);
        }
        break;
      case WriteOutcome.denied:
        AppMessenger.error(context, MessagePolicy.writeDenied);
        break;
      case WriteOutcome.failed:
        AppMessenger.error(context, MessagePolicy.actionError('αποθήκευσης'));
        break;
    }
  }
}

// ============================================================
// TAGS SECTION (για χρήση μέσα στο Details step)
// ============================================================

class _TagsSection extends StatelessWidget {
  const _TagsSection();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<TransactionEntryState>();
    final brightness = Theme.of(context).brightness;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: Divider(color: ColorsUI.getDivider(brightness), height: 1),
        ),
        const SizedBox(height: 12),
        TagSelectorWidget(
          selectedTagIds: state.selectedTagIds,
          onChanged: (ids) => state.setSelectedTagIds(ids),
          allowCreate: true,
        ),
      ],
    );
  }
}
// ============================================================
// SCHEDULE TRANSACTION DIALOG
// ============================================================

enum ScheduleChoice { scheduled, immediate }

Future<ScheduleChoice?> _showScheduleTransactionDialog(
  BuildContext context,
  DateTime date,
  String transactionType,
  double amount,
) async {
  final brightness = Theme.of(context).brightness;
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final selectedDay = DateTime(date.year, date.month, date.day);
  final daysAhead = selectedDay.difference(today).inDays;

  String typeLabel;
  Color typeColor;
  IconData typeIcon;

  switch (transactionType) {
    case 'income':
      typeLabel = 'Έσοδο';
      typeColor = brightness == Brightness.light
          ? const Color(0xFF2E7D32)
          : const Color(0xFF81C784);
      typeIcon = Icons.add_circle;
      break;
    case 'expense':
      typeLabel = 'Έξοδο';
      typeColor = brightness == Brightness.light
          ? const Color(0xFFC62828)
          : const Color(0xFFE57373);
      typeIcon = Icons.remove_circle;
      break;
    case 'transfer':
      typeLabel = 'Μεταφορά';
      typeColor = brightness == Brightness.light
          ? const Color(0xFF0277BD)
          : const Color(0xFF64B5F6);
      typeIcon = Icons.swap_horiz;
      break;
    default:
      typeLabel = 'Κίνηση';
      typeColor = brightness == Brightness.light
          ? const Color(0xFF6750A4)
          : const Color(0xFFD0BCFF);
      typeIcon = Icons.receipt;
  }

  final result = await showDialog<ScheduleChoice>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => AlertDialog(
      title: Row(
        children: [
          ExcludeSemantics(
            child: Icon(Icons.event_available, color: typeColor, size: 28),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Semantics(
              header: true,
              child: Text('Προγραμματισμός Κίνησης'),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Επιλέξατε μελλοντική ημερομηνία:',
              style: TextStyle(
                fontSize: 15,
                color: brightness == Brightness.light
                    ? const Color(0xFF1C1B1F)
                    : const Color(0xFFE6E1E5),
              ),
            ),
            const SizedBox(height: 16),

            // Date card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: typeColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: typeColor, width: 2),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      ExcludeSemantics(
                        child: Icon(typeIcon, color: typeColor, size: 24),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              typeLabel,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: typeColor,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              CurrencyFormatter.format(amount),
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: typeColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Divider(color: typeColor.withValues(alpha: 0.3)),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ExcludeSemantics(
                        child: Icon(
                          Icons.calendar_today,
                          color: typeColor,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${date.day}/${date.month}/${date.year}',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: typeColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'σε $daysAhead ${daysAhead == 1 ? 'ημέρα' : 'ημέρες'}',
                    style: TextStyle(fontSize: 12, color: typeColor),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Options explanation
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color:
                    (brightness == Brightness.light
                            ? const Color(0xFF0277BD)
                            : const Color(0xFF64B5F6))
                        .withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color:
                      (brightness == Brightness.light
                              ? const Color(0xFF0277BD)
                              : const Color(0xFF64B5F6))
                          .withValues(alpha: 0.3),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ExcludeSemantics(
                        child: Icon(
                          Icons.info_outline,
                          color: brightness == Brightness.light
                              ? const Color(0xFF0277BD)
                              : const Color(0xFF64B5F6),
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Επιλέξτε τρόπο εκτέλεσης:',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: brightness == Brightness.light
                              ? const Color(0xFF0277BD)
                              : const Color(0xFF64B5F6),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildOption(
                    brightness,
                    icon: Icons.schedule,
                    title: 'Προγραμματισμός',
                    description:
                        'Η κίνηση θα εκτελεστεί αυτόματα την προγραμματισμένη ημερομηνία. Τα υπόλοιπα θα ενημερωθούν τότε.',
                  ),
                  const SizedBox(height: 8),
                  _buildOption(
                    brightness,
                    icon: Icons.flash_on,
                    title: 'Άμεση Εκτέλεση',
                    description:
                        'Η κίνηση θα καταχωρηθεί τώρα με τη σημερινή ημερομηνία. Τα υπόλοιπα θα ενημερωθούν αμέσως.',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        // Cancel
        TextButton(
          onPressed: () {
            DebugConfig.print('❌ User clicked Cancel in schedule dialog');
            Navigator.pop(dialogContext);
          },
          child: const Text('Ακύρωση'),
        ),

        // Immediate
        TextButton.icon(
          onPressed: () {
            DebugConfig.print('⚡ User clicked Immediate in schedule dialog');
            Navigator.pop(dialogContext, ScheduleChoice.immediate);
          },
          icon: const ExcludeSemantics(child: Icon(Icons.flash_on, size: 20)),
          label: const Text('Άμεση'),
        ),

        ElevatedButton.icon(
          onPressed: () {
            DebugConfig.print('📅 User clicked Schedule in schedule dialog');
            Navigator.pop(dialogContext, ScheduleChoice.scheduled);
          },
          icon: const ExcludeSemantics(child: Icon(Icons.schedule, size: 20)),
          label: const Text('Προγραμματισμός'),
          style: ElevatedButton.styleFrom(
            backgroundColor: typeColor,
            foregroundColor: Colors.white,
          ),
        ),
      ],
    ),
  );

  return result;
}

Widget _buildOption(
  Brightness brightness, {
  required IconData icon,
  required String title,
  required String description,
}) {
  final textColor = brightness == Brightness.light
      ? const Color(0xFF49454F)
      : const Color(0xFFCAC4D0);

  return Semantics(
    label: '$title. $description',
    child: ExcludeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: textColor),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: TextStyle(fontSize: 12, color: textColor),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

// ============================================================
// SAVE SCHEDULED TRANSACTION
// ============================================================

Future<void> _saveScheduledTransaction({
  required BuildContext context,
  required String userId,
  required bool isTransfer,
  required bool isIncome,
  required String accountUuid,
  String? targetAccountUuid,
  String? categoryUuid,
  String? subcategoryUuid,
  required double amount,
  required DateTime date,
  String? notes,
  required String currency,
  List<String>? tagIds,
  String? transactionUuid,
}) async {
  final scheduledService = ScheduledTransactionsService();

  try {
    if (isTransfer) {
      if (targetAccountUuid == null) {
        throw Exception('Target account is required for transfers');
      }

      await scheduledService.createScheduledTransfer(
        userId: userId,
        sourceAccountUuid: accountUuid,
        targetAccountUuid: targetAccountUuid,
        amount: amount,
        scheduledDate: date,
        notes: notes,
        currency: currency,
        tagIds: tagIds,
      );
    } else {
      if (categoryUuid == null) {
        throw Exception('Category is required for transactions');
      }

      await scheduledService.createScheduledTransaction(
        userId: userId,
        accountUuid: accountUuid,
        categoryUuid: categoryUuid,
        subcategoryUuid: subcategoryUuid,
        amount: amount,
        transactionType: isIncome ? 'income' : 'expense',
        scheduledDate: date,
        notes: notes,
        currency: currency,
        tagIds: tagIds,
        transactionUuid: transactionUuid,
      );
    }

    DebugConfig.print('✅ Scheduled transaction saved successfully');
  } catch (e) {
    DebugConfig.print('❌ Error saving scheduled transaction: $e');
    rethrow;
  }
}

// ============================================================
// SELECTABLE TILE (Reusable for Categories & Subcategories)
// ============================================================

class _SelectableTile extends StatelessWidget {
  final String name;
  final String iconPath;
  final VoidCallback onTap;

  const _SelectableTile({
    required this.name,
    required this.iconPath,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: ColorsUI.getSurface(brightness),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: ColorsUI.getBorder(brightness)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Icon
            ExcludeSemantics(
              child: Image.asset(
                iconPath,
                width: 48,
                height: 48,
                errorBuilder: (context, error, stackTrace) {
                  return Icon(
                    Icons.category,
                    size: 48,
                    color: ColorsUI.getPrimary(brightness),
                  );
                },
              ),
            ),

            const SizedBox(height: 8),

            // Name
            ExcludeSemantics(
              child: Text(
                name,
                textAlign: TextAlign.center,
                style: TypographyUI.bodySmall(brightness),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// END OF FILE
// ============================================================
