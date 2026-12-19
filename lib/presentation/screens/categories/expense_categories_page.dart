// ============================================================
// FILE: expense_categories_page.dart
// Path: lib/presentation/screens/categories/expense_categories_page.dart
// Ρόλος: Διαχείριση κατηγοριών εξόδων με υποκατηγορίες
// ============================================================

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:family_economy/core/theme/ui_tokens.dart';
import 'package:family_economy/core/accessibility/accessibility_service.dart';
import 'package:family_economy/core/messaging/app_messenger.dart';
import 'package:family_economy/core/session/session_scope.dart';
import 'package:family_economy/core/utils/category_lifecycle_policy.dart';
import 'package:family_economy/core/utils/icon_mapper.dart';
import 'package:family_economy/providers/categories_provider.dart';
import 'package:family_economy/presentation/dialogs/category_actions_dialog.dart';
import 'package:family_economy/presentation/dialogs/edit_category_dialog.dart';
import 'package:family_economy/presentation/dialogs/create_type_selector_dialog.dart';

class ExpenseCategoriesPage extends StatefulWidget {
  const ExpenseCategoriesPage({super.key});

  @override
  State<ExpenseCategoriesPage> createState() => _ExpenseCategoriesPageState();
}

class _ExpenseCategoriesPageState extends State<ExpenseCategoriesPage> {
  // Κρατάμε ποιες κατηγορίες είναι ανοιχτές
  final Set<String> _expandedCategories = {};

  /// E150: κλειδιά ελέγχου διαγραφής που βρίσκονται σε εξέλιξη (αγνόηση
  /// διπλού tap χωρίς spinner/νέο widget).
  final Set<String> _checkingIds = {};

  @override
  void initState() {
    super.initState();
    AccessibilityService.announceAfterFirstFrame(
      context,
      'Σελίδα Κατηγοριών Εξόδων. Διαχειριστείτε τις κατηγορίες και υποκατηγορίες σας.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final userId = context.session.userId;

    return ChangeNotifierProvider<CategoriesProvider>(
      create: (_) => CategoriesProvider(userId: userId),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Κατηγορίες Εξόδων'),
          centerTitle: true,
          elevation: 0,
        ),
        body: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 720, // 👈 πλάτος για tablet/desktop
            ),
            child: Consumer<CategoriesProvider>(
              builder: (context, provider, child) {
                if (provider.isLoading) {
                  return _buildLoadingState();
                }

                if (provider.error != null) {
                  return _buildErrorState();
                }

                final categories = provider.getCategoriesByType('expense');

                if (categories.isEmpty) {
                  return _buildEmptyState();
                }

                return _buildCategoriesList(categories, provider);
              },
            ),
          ),
        ),
        floatingActionButton: Builder(
          builder: (ctx) => FloatingActionButton(
            onPressed: () => _handleCreate(ctx),
            backgroundColor: ColorsUI.getExpenseColor(ctx.brightness),
            tooltip: 'Δημιουργία νέας κατηγορίας ή υποκατηγορίας',
            child: ExcludeSemantics(
              child: Icon(
                Icons.add,
                color: ColorsUI.getOnPrimary(ctx.brightness),
                size: 28,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return Semantics(
      liveRegion: true,
      label: 'Φόρτωση κατηγοριών. Παρακαλώ περιμένετε.',
      excludeSemantics: true,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(
              child: CircularProgressIndicator(
                color: ColorsUI.getPrimary(context.brightness),
              ),
            ),
            const SizedBox(height: 16),
            Text('Φόρτωση κατηγοριών...', style: context.bodyMd),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(
              child: Icon(
                Icons.error_outline_rounded,
                size: 64,
                color: ColorsUI.getError(context.brightness),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Σφάλμα φόρτωσης',
              style: context.titleLg.copyWith(
                color: ColorsUI.getError(context.brightness),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Δοκιμάστε ξανά αργότερα.',
              style: context.bodyMd,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(
              child: Icon(
                Icons.category_outlined,
                size: 64,
                color: context.cText2,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Δεν υπάρχουν κατηγορίες εξόδων',
              style: context.titleMd,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoriesList(
    List<CategoryModel> categories,
    CategoriesProvider provider,
  ) {
    return ListView.builder(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.of(context).padding.bottom + 80,
      ),
      itemCount: categories.length,
      itemBuilder: (context, index) {
        final category = categories[index];
        final isExpanded = _expandedCategories.contains(category.uuid);
        final subcategories = provider.getSubcategoriesForCategory(
          category.uuid,
        );

        return _CategoryCard(
          category: category,
          subcategories: subcategories,
          isExpanded: isExpanded,
          onToggleExpand: () {
            setState(() {
              if (isExpanded) {
                _expandedCategories.remove(category.uuid);
                AccessibilityService.announcePolite(
                  'Έκλεισε η κατηγορία ${category.name}',
                );
              } else {
                _expandedCategories.add(category.uuid);
                AccessibilityService.announcePolite(
                  'Άνοιξε η κατηγορία ${category.name} με ${subcategories.length} υποκατηγορίες',
                );
              }
            });
          },
          onCategoryTap: () => _handleCategoryTap(category),
          onSubcategoryTap: (subcategory) =>
              _handleSubcategoryTap(category, subcategory),
        );
      },
    );
  }

  Future<void> _handleCategoryTap(CategoryModel category) async {
    final provider = context.read<CategoriesProvider>();
    final key = 'cat:${category.uuid}';
    if (!_checkingIds.add(key)) return;

    CategoryDeleteDecision decision;
    try {
      decision = await provider.checkCanDelete(categoryUuid: category.uuid);
    } finally {
      _checkingIds.remove(key);
    }

    if (!mounted) return;

    final action = await showDialog<String>(
      context: context,
      builder: (dialogContext) =>
          CategoryActionsDialog(title: category.name, deleteDecision: decision),
    );

    if (!mounted || action == null || action == 'cancel') return;

    if (action == 'edit') {
      await _editCategory(category);
    } else if (action == 'delete') {
      await _deleteCategory(category);
    }
  }

  Future<void> _handleSubcategoryTap(
    CategoryModel category,
    SubcategoryModel subcategory,
  ) async {
    final provider = context.read<CategoriesProvider>();
    final key = 'sub:${category.uuid}:${subcategory.uuid}';
    if (!_checkingIds.add(key)) return;

    CategoryDeleteDecision decision;
    try {
      decision = await provider.checkCanDelete(
        categoryUuid: category.uuid,
        subcategoryUuid: subcategory.uuid,
      );
    } finally {
      _checkingIds.remove(key);
    }

    if (!mounted) return;

    final action = await showDialog<String>(
      context: context,
      builder: (dialogContext) => CategoryActionsDialog(
        title: subcategory.name,
        deleteDecision: decision,
      ),
    );

    if (!mounted || action == null || action == 'cancel') return;

    if (action == 'edit') {
      await _editSubcategory(category, subcategory);
    } else if (action == 'delete') {
      await _deleteSubcategory(category, subcategory);
    }
  }

  void _showWriteResult(
    BuildContext ctx,
    CategoryWriteResult result, {
    required String successText,
    required String failureAction,
  }) {
    if (!mounted) return;
    final rejection = result.rejection;
    if (rejection != null) {
      AppMessenger.error(ctx, rejection.message);
      return;
    }
    AppMessenger.showWriteOutcome(
      ctx,
      result.outcomeResult!,
      successText: successText,
      failureAction: failureAction,
    );
  }

  Future<void> _editCategory(CategoryModel category) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) => EditCategoryDialog(
        currentName: category.name,
        currentIconIndex: category.iconIndex,
        type: 'expense',
        isSubcategory: false,
      ),
    );

    if (!mounted || result == null) return;

    final provider = context.read<CategoriesProvider>();
    final writeResult = await provider.updateCategory(
      categoryUuid: category.uuid,
      name: result['name'] as String,
      iconIndex: result['icon_index'] as int?,
    );

    if (!mounted) return;
    _showWriteResult(
      context,
      writeResult,
      successText: 'Η κατηγορία ενημερώθηκε επιτυχώς',
      failureAction: 'ενημέρωσης κατηγορίας',
    );
  }

  Future<void> _editSubcategory(
    CategoryModel category,
    SubcategoryModel subcategory,
  ) async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) => EditCategoryDialog(
        currentName: subcategory.name,
        currentIconIndex: subcategory.iconIndex,
        type: 'expense',
        isSubcategory: true,
      ),
    );

    if (!mounted || result == null) return;

    final provider = context.read<CategoriesProvider>();
    final writeResult = await provider.updateSubcategory(
      categoryUuid: category.uuid,
      subcategoryUuid: subcategory.uuid,
      name: result['name'] as String,
      iconIndex: result['icon_index'] as int?,
    );

    if (!mounted) return;
    _showWriteResult(
      context,
      writeResult,
      successText: 'Η υποκατηγορία ενημερώθηκε επιτυχώς',
      failureAction: 'ενημέρωσης υποκατηγορίας',
    );
  }

  Future<void> _deleteCategory(CategoryModel category) async {
    // Confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Επιβεβαίωση Διαγραφής'),
        content: Text(
          'Είστε σίγουροι ότι θέλετε να διαγράψετε την κατηγορία "${category.name}";\n\nΗ ενέργεια δεν μπορεί να αναιρεθεί.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Ακύρωση'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: ColorsUI.getError(dialogContext.brightness),
              foregroundColor: ColorsUI.getOnError(dialogContext.brightness),
            ),
            child: const Text('Διαγραφή'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;

    final provider = context.read<CategoriesProvider>();
    final writeResult = await provider.deleteCategory(
      categoryUuid: category.uuid,
    );

    if (!mounted) return;
    _showWriteResult(
      context,
      writeResult,
      successText: 'Η κατηγορία διαγράφηκε επιτυχώς',
      failureAction: 'διαγραφής κατηγορίας',
    );
  }

  Future<void> _deleteSubcategory(
    CategoryModel category,
    SubcategoryModel subcategory,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Επιβεβαίωση Διαγραφής'),
        content: Text(
          'Είστε σίγουροι ότι θέλετε να διαγράψετε την υποκατηγορία "${subcategory.name}";\n\nΗ ενέργεια δεν μπορεί να αναιρεθεί.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Ακύρωση'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: ColorsUI.getError(dialogContext.brightness),
              foregroundColor: ColorsUI.getOnError(dialogContext.brightness),
            ),
            child: const Text('Διαγραφή'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;

    final provider = context.read<CategoriesProvider>();
    final writeResult = await provider.deleteSubcategory(
      categoryUuid: category.uuid,
      subcategoryUuid: subcategory.uuid,
    );

    if (!mounted) return;
    _showWriteResult(
      context,
      writeResult,
      successText: 'Η υποκατηγορία διαγράφηκε επιτυχώς',
      failureAction: 'διαγραφής υποκατηγορίας',
    );
  }
  // ============================================================
  // CREATE (Category / Subcategory) - Expense
  // ============================================================

  Future<void> _handleCreate(BuildContext ctx) async {
    final createType = await showDialog<String>(
      context: ctx,
      builder: (_) => const CreateTypeSelectorDialog(categoryType: 'expense'),
    );

    if (!mounted || createType == null) return;

    if (createType == 'category') {
      if (!context.mounted) return;
      await _createCategory(ctx);
    } else if (createType == 'subcategory') {
      if (!context.mounted) return;
      await _createSubcategory(ctx);
    }
  }

  Future<void> _createCategory(BuildContext ctx) async {
    final provider = ctx.read<CategoriesProvider>();

    final result = await showDialog<Map<String, dynamic>>(
      context: ctx,
      builder: (_) => const EditCategoryDialog(
        currentName: '',
        currentIconIndex: null,
        type: 'expense',
        isSubcategory: false,
      ),
    );

    if (!mounted || result == null) return;

    final writeResult = await provider.createCategory(
      type: 'expense',
      name: result['name'] as String,
      iconIndex: result['icon_index'] as int?,
    );

    if (!mounted || !ctx.mounted) return;
    _showWriteResult(
      ctx,
      writeResult,
      successText: 'Η κατηγορία δημιουργήθηκε',
      failureAction: 'δημιουργίας κατηγορίας',
    );
  }

  Future<void> _createSubcategory(BuildContext ctx) async {
    final provider = ctx.read<CategoriesProvider>();
    final categories = provider.getCategoriesByType('expense');

    if (categories.isEmpty) {
      _showError(ctx, 'Δημιουργήστε πρώτα μια κατηγορία');
      return;
    }

    final selectedCategory = await _showCategorySelector(ctx, categories);
    if (!mounted || selectedCategory == null) return;
    if (!context.mounted) return;
    final result = await showDialog<Map<String, dynamic>>(
      context: ctx,
      builder: (_) => const EditCategoryDialog(
        currentName: '',
        currentIconIndex: null,
        type: 'expense',
        isSubcategory: true,
      ),
    );

    if (!mounted || result == null) return;

    final writeResult = await provider.createSubcategory(
      categoryUuid: selectedCategory.uuid,
      name: result['name'] as String,
      iconIndex: result['icon_index'] as int?,
    );

    if (!mounted || !ctx.mounted) return;
    _showWriteResult(
      ctx,
      writeResult,
      successText: 'Η υποκατηγορία δημιουργήθηκε',
      failureAction: 'δημιουργίας υποκατηγορίας',
    );
  }

  Future<CategoryModel?> _showCategorySelector(
    BuildContext ctx,
    List<CategoryModel> categories,
  ) async {
    return showDialog<CategoryModel>(
      context: ctx,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Επιλογή Κατηγορίας'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: categories.length,
            itemBuilder: (context, index) {
              final cat = categories[index];
              final iconPath = IconMapper.getIconPath(
                'category',
                cat.iconIndex,
                categoryType: 'expense',
              );

              return ListTile(
                leading: ExcludeSemantics(
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: ColorsUI.getExpenseColor(
                        context.brightness,
                      ).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.asset(
                        iconPath,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Icon(
                          Icons.folder_outlined,
                          color: ColorsUI.getExpenseColor(context.brightness),
                        ),
                      ),
                    ),
                  ),
                ),
                title: Text(cat.name),
                onTap: () => Navigator.of(dialogContext).pop(cat),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Ακύρωση'),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Snack helpers
  // ============================================================

  void _showError(BuildContext ctx, String message) {
    AppMessenger.error(ctx, message);
  }
}

// ============================================================
// CATEGORY CARD WIDGET
// ============================================================

class _CategoryCard extends StatelessWidget {
  final CategoryModel category;
  final List<SubcategoryModel> subcategories;
  final bool isExpanded;
  final VoidCallback onToggleExpand;
  final VoidCallback onCategoryTap;
  final void Function(SubcategoryModel) onSubcategoryTap;

  const _CategoryCard({
    required this.category,
    required this.subcategories,
    required this.isExpanded,
    required this.onToggleExpand,
    required this.onCategoryTap,
    required this.onSubcategoryTap,
  });

  @override
  Widget build(BuildContext context) {
    final iconPath = IconMapper.getIconPath(
      'category',
      category.iconIndex,
      categoryType: 'expense',
    );

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          // Κύρια κάρτα κατηγορίας
          InkWell(
            onTap: onCategoryTap,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  // Icon
                  ExcludeSemantics(
                    child: Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: ColorsUI.getExpenseColor(
                          context.brightness,
                        ).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.asset(
                          iconPath,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Icon(
                            Icons.category_rounded,
                            size: 32,
                            color: ColorsUI.getExpenseColor(context.brightness),
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 16),

                  // Name
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(category.name, style: context.titleMd),
                        if (subcategories.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          ExcludeSemantics(
                            child: Text(
                              '${subcategories.length} υποκατηγορίες',
                              style: context.bodySm.copyWith(
                                color: context.cText2,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  // Expand button (αν έχει υποκατηγορίες)
                  if (subcategories.isNotEmpty)
                    AccessibilityService.accessibleButton(
                      label: isExpanded ? 'Κλείσιμο' : 'Άνοιγμα',
                      hint:
                          'Πατήστε για ${isExpanded ? 'κλείσιμο' : 'εμφάνιση'} υποκατηγοριών',
                      onPressed: onToggleExpand,
                      child: AnimatedRotation(
                        turns: isExpanded ? 0.5 : 0.0,
                        duration: const Duration(milliseconds: 200),
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 32,
                          color: context.cPrimary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          // Υποκατηγορίες (expandable)
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Column(
              children: [
                Divider(
                  height: 1,
                  thickness: 1,
                  color: ColorsUI.getDivider(context.brightness),
                ),
                ...subcategories.map(
                  (sub) => _SubcategoryTile(
                    subcategory: sub,
                    onTap: () => onSubcategoryTap(sub),
                  ),
                ),
              ],
            ),
            crossFadeState: isExpanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 200),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// SUBCATEGORY TILE WIDGET
// ============================================================

class _SubcategoryTile extends StatelessWidget {
  final SubcategoryModel subcategory;
  final VoidCallback onTap;

  const _SubcategoryTile({required this.subcategory, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final iconPath = IconMapper.getIconPath(
      'subcategory',
      subcategory.iconIndex,
      categoryType: 'expense',
    );

    return AccessibilityService.accessibleButton(
      label: subcategory.name,
      hint: 'Πατήστε για επεξεργασία ή διαγραφή',
      onPressed: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            const SizedBox(width: 32), // Indent
            // Icon
            ExcludeSemantics(
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: ColorsUI.getExpenseColor(
                    context.brightness,
                  ).withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.asset(
                    iconPath,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Icon(
                      Icons.subdirectory_arrow_right_rounded,
                      size: 20,
                      color: ColorsUI.getExpenseColor(context.brightness),
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(width: 12),

            // Name
            Expanded(child: Text(subcategory.name, style: context.bodyMd)),

            // Arrow
            ExcludeSemantics(
              child: Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: context.cText2.withValues(alpha: 0.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
