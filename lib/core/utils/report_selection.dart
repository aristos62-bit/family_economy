// ============================================================
// FILE: report_selection.dart
// Path: lib/core/utils/report_selection.dart
// Ρόλος: Ενιαία επιλογή λογαριασμών/κατηγοριών/υποκατηγοριών για αναφορές
// (E148): sync/defaults, νέες υποκατηγορίες, E114/AUD-060 χωρίς υποκατηγορία
// και ορφανές, collapse πλήρους επιλογής, validation, deterministic
// signature/snapshot και σημειώσεις εξαιρέσεων.
// Καθαρό Dart: χωρίς Flutter/Firebase/providers.
// ============================================================

import 'package:family_economy/core/utils/stats_report_policy.dart';
import 'package:family_economy/core/utils/subcategory_policy.dart';

/// Στοιχείο καταλόγου για σημειώσεις εξαιρέσεων (id + εμφανιζόμενο όνομα).
typedef ReportSelectionItem = ({String id, String name});

/// Σύνολα φίλτρων προς το SPoT (`MovementSumPolicy`).
///
/// Κενό σύνολο = χωρίς περιορισμό (βλ. `MovementSumOptions`). Η σελίδα
/// φροντίζει να έχει περάσει validation πριν τα χρησιμοποιήσει.
class ReportFilterSets {
  const ReportFilterSets({
    this.accountIds = const <String>{},
    this.categoryIds = const <String>{},
    this.subcategoryIds = const <String>{},
    this.withoutSubcategoryCategoryIds = const <String>{},
    this.orphanSubcategoryCategoryIds = const <String>{},
  });

  final Set<String> accountIds;
  final Set<String> categoryIds;
  final Set<String> subcategoryIds;
  final Set<String> withoutSubcategoryCategoryIds;
  final Set<String> orphanSubcategoryCategoryIds;
}

/// Πολιτική default νέας υποκατηγορίας κατά τον συγχρονισμό.
enum NewSubcategoryDefault {
  /// Ακολουθεί την κατάσταση της κατηγορίας (stats4).
  followCategory,

  /// Παίρνει `wasFullySelected` της κατηγορίας (AUD-060, stats_page).
  wasFullySelected,
}

/// Επιλογή αναφοράς (E148): ids/maps, χωρίς εξωτερικές εξαρτήσεις.
class ReportSelection {
  ReportSelection({
    Map<String, bool>? selectedAccounts,
    Map<String, bool>? selectedCategories,
    Map<String, Map<String, bool>>? selectedSubcategories,
  })  : selectedAccounts = <String, bool>{...?selectedAccounts},
        selectedCategories = <String, bool>{...?selectedCategories},
        selectedSubcategories = <String, Map<String, bool>>{
          if (selectedSubcategories != null)
            for (final entry in selectedSubcategories.entries)
              entry.key: <String, bool>{...entry.value},
        };

  final Map<String, bool> selectedAccounts;
  final Map<String, bool> selectedCategories;
  final Map<String, Map<String, bool>> selectedSubcategories;

  /// Deep snapshot για `_CalcInput` / ασφαλή απομόνωση από αλλαγές UI.
  ReportSelection copy() => ReportSelection(
        selectedAccounts: selectedAccounts,
        selectedCategories: selectedCategories,
        selectedSubcategories: selectedSubcategories,
      );

  // ============================================================
  // ΣΥΓΧΡΟΝΙΣΜΟΣ ΜΕ PROVIDERS
  // ============================================================

  /// Νέα ids → [defaultSelected]· ids εκτός λίστας αφαιρούνται.
  void syncAccounts(
    Iterable<String> visibleAccountIds, {
    bool defaultSelected = true,
  }) {
    final ids = visibleAccountIds.toSet();
    for (final id in ids) {
      selectedAccounts.putIfAbsent(id, () => defaultSelected);
    }
    selectedAccounts.removeWhere((id, _) => !ids.contains(id));
  }

  /// Νέα ids → [defaultSelected]· μη ορατές κατηγορίες και τα sub maps τους
  /// αφαιρούνται.
  void syncCategories(
    Iterable<String> visibleCategoryIds, {
    bool defaultSelected = true,
  }) {
    final ids = visibleCategoryIds.toSet();
    for (final id in ids) {
      selectedCategories.putIfAbsent(id, () => defaultSelected);
    }
    selectedCategories.removeWhere((id, _) => !ids.contains(id));
    selectedSubcategories.removeWhere((id, _) => !ids.contains(id));
  }

  /// Συγχρονισμός ενεργών υποκατηγοριών μιας κατηγορίας.
  ///
  /// - [NewSubcategoryDefault.followCategory]: νέα υποκατηγορία επιλεγμένη
  ///   αν η κατηγορία είναι επιλεγμένη, αλλιώς ξετσεκαρισμένη.
  /// - [NewSubcategoryDefault.wasFullySelected]: νέα υποκατηγορία παίρνει
  ///   `wasFullySelected` πριν την προσθήκη (AUD-060, stats_page).
  void syncSubcategories(
    String categoryId,
    Iterable<String> activeSubcategoryIds, {
    NewSubcategoryDefault newDefault = NewSubcategoryDefault.followCategory,
  }) {
    final active = activeSubcategoryIds.toSet();
    final subMap = selectedSubcategories.putIfAbsent(
      categoryId,
      () => <String, bool>{},
    );
    subMap.removeWhere((id, _) => !active.contains(id));

    final categorySelected = selectedCategories[categoryId] == true;
    final wasFullySelected = SubcategoryPolicy.selectsWithoutSubcategory(
      categorySelected: categorySelected,
      activeSubcategoryIds: subMap.keys,
      selectedBySubcategoryId: subMap,
    );
    final selectedForNew = newDefault == NewSubcategoryDefault.followCategory
        ? categorySelected
        : wasFullySelected;
    for (final id in active) {
      subMap.putIfAbsent(id, () => selectedForNew);
    }
  }

  /// Καθαρισμός επιλογών κατηγοριών/υποκατηγοριών (π.χ. αλλαγή τύπου κίνησης).
  void clearCategorySelections() {
    selectedCategories.clear();
    selectedSubcategories.clear();
  }

  // ============================================================
  // ΑΛΛΑΓΕΣ UI
  // ============================================================

  void setAccountSelection(String accountId, bool selected) {
    selectedAccounts[accountId] = selected;
  }

  /// Επιλογή κατηγορίας → cascade σε όλες τις ενεργές υποκατηγορίες.
  void setCategorySelection(
    String categoryId,
    bool selected,
    Iterable<String> activeSubcategoryIds,
  ) {
    selectedCategories[categoryId] = selected;
    final subMap = selectedSubcategories.putIfAbsent(
      categoryId,
      () => <String, bool>{},
    );
    for (final id in activeSubcategoryIds) {
      subMap[id] = selected;
    }
  }

  /// Επιλογή υποκατηγορίας: `true` ενεργοποιεί την κατηγορία· `false` την
  /// απενεργοποιεί μόνο όταν δεν μένει καμία επιλεγμένη υποκατηγορία.
  void setSubcategorySelection(
    String categoryId,
    String subcategoryId,
    bool selected,
  ) {
    final subMap = selectedSubcategories.putIfAbsent(
      categoryId,
      () => <String, bool>{},
    );
    subMap[subcategoryId] = selected;
    if (selected) {
      selectedCategories[categoryId] = true;
    } else if (!subMap.values.any((v) => v)) {
      selectedCategories[categoryId] = false;
    }
  }

  // ============================================================
  // VALIDATION
  // ============================================================

  bool hasAnyAccountSelection({required Iterable<String> visibleAccountIds}) =>
      visibleAccountIds.any((id) => selectedAccounts[id] == true);

  bool hasAnyCategorySelection({
    required Iterable<String> visibleCategoryIds,
    required Map<String, List<String>> activeSubcategoryIdsByCategory,
  }) {
    for (final catId in visibleCategoryIds) {
      final activeSubs =
          activeSubcategoryIdsByCategory[catId] ?? const <String>[];
      final subMap =
          selectedSubcategories[catId] ?? const <String, bool>{};
      if (SubcategoryPolicy.hasAnySelection(
        categorySelected: selectedCategories[catId] == true,
        activeSubcategoryIds: activeSubs,
        selectedBySubcategoryId: subMap,
      )) {
        return true;
      }
    }
    return false;
  }

  // ============================================================
  // ΦΙΛΤΡΑ SPoT
  // ============================================================

  /// Χτίζει τα φίλτρα για `MovementSumPolicy.optionsFor`.
  ///
  /// Με [collapseFullSelection] (default) όταν είναι επιλεγμένα όλα τα
  /// ορατά, το αντίστοιχο φίλτρο γίνεται κενό (= χωρίς περιορισμό).
  /// Το «πλήρες» για κατηγορίες απαιτεί όλες τις ορατές κατηγορίες και όλες
  /// τις ενεργές υποκατηγορίες τους επιλεγμένες.
  ReportFilterSets filterSets({
    required Iterable<String> visibleAccountIds,
    required Iterable<String> visibleCategoryIds,
    required Map<String, List<String>> activeSubcategoryIdsByCategory,
    bool collapseFullSelection = true,
  }) {
    final accountList = visibleAccountIds.toList();
    final categoryList = visibleCategoryIds.toList();

    final allAccountsSelected = accountList.isNotEmpty &&
        accountList.every((id) => selectedAccounts[id] == true);

    var allCategoriesSelected = categoryList.isNotEmpty;
    if (allCategoriesSelected) {
      for (final catId in categoryList) {
        if (selectedCategories[catId] != true) {
          allCategoriesSelected = false;
          break;
        }
        final activeSubs =
            activeSubcategoryIdsByCategory[catId] ?? const <String>[];
        final subMap =
            selectedSubcategories[catId] ?? const <String, bool>{};
        if (activeSubs.any((id) => subMap[id] != true)) {
          allCategoriesSelected = false;
          break;
        }
      }
    }

    final accountIds = collapseFullSelection && allAccountsSelected
        ? <String>{}
        : <String>{
            for (final id in accountList)
              if (selectedAccounts[id] == true) id,
          };

    if (collapseFullSelection && allCategoriesSelected) {
      return ReportFilterSets(accountIds: accountIds);
    }

    final categoryIds = <String>{
      for (final id in categoryList)
        if (selectedCategories[id] == true) id,
    };
    final subcategoryIds = <String>{};
    for (final catId in categoryList) {
      final activeSubs =
          activeSubcategoryIdsByCategory[catId] ?? const <String>[];
      final subMap =
          selectedSubcategories[catId] ?? const <String, bool>{};
      for (final subId in activeSubs) {
        if (subMap[subId] == true) subcategoryIds.add(subId);
      }
    }

    // E114/AUD-060: «χωρίς υποκατηγορία» και ορφανές μόνο για κατηγορίες
    // επιλεγμένες με όλες τις ενεργές υποκατηγορίες τους.
    final withoutSubcategoryCategoryIds =
        StatsReportPolicy.categoryIdsSelectingWithoutSubcategory(
      visibleCategoryIds: categoryList,
      selectedCategories: selectedCategories,
      activeSubIdsByCategory: activeSubcategoryIdsByCategory,
      selectedSubcategories: selectedSubcategories,
    );

    return ReportFilterSets(
      accountIds: accountIds,
      categoryIds: categoryIds,
      subcategoryIds: subcategoryIds,
      withoutSubcategoryCategoryIds: withoutSubcategoryCategoryIds,
      orphanSubcategoryCategoryIds: <String>{
        ...withoutSubcategoryCategoryIds,
      },
    );
  }

  // ============================================================
  // DETERMINISTIC SIGNATURE / SNAPSHOT
  // ============================================================

  /// Signature ανεξάρτητη από τη σειρά εισαγωγής (ταξινομημένα κλειδιά).
  String signature() {
    final subKeys = selectedSubcategories.keys.toList()..sort();
    final subPart = subKeys
        .map((catId) =>
            '$catId:${_encodeBoolMap(selectedSubcategories[catId]!)}')
        .join(';');
    return 'A[${_encodeBoolMap(selectedAccounts)}]'
        '|C[${_encodeBoolMap(selectedCategories)}]'
        '|S[$subPart]';
  }

  static String _encodeBoolMap(Map<String, bool> map) {
    final keys = map.keys.toList()..sort();
    return keys.map((key) => '$key=${map[key] == true ? 1 : 0}').join(',');
  }

  // ============================================================
  // ΣΗΜΕΙΩΣΗ ΕΞΑΙΡΕΣΕΩΝ
  // ============================================================

  /// Labels εξαιρέσεων σε σταθερή σειρά καταλόγων (provider order).
  ///
  /// - `Λογαριασμός: X`
  /// - `Κατηγορία: Y`
  /// - `Y › Z` (υποκατηγορίες μόνο επιλεγμένης κατηγορίας)
  List<String> exclusionLabels({
    required Iterable<ReportSelectionItem> accounts,
    required Iterable<ReportSelectionItem> categories,
    required Map<String, List<ReportSelectionItem>> subcategoriesByCategory,
  }) {
    final labels = <String>[];
    for (final account in accounts) {
      if (selectedAccounts[account.id] == false) {
        labels.add('Λογαριασμός: ${account.name}');
      }
    }
    for (final category in categories) {
      if (selectedCategories[category.id] == false) {
        labels.add('Κατηγορία: ${category.name}');
        continue;
      }
      final subs = subcategoriesByCategory[category.id] ??
          const <ReportSelectionItem>[];
      final subMap =
          selectedSubcategories[category.id] ?? const <String, bool>{};
      for (final sub in subs) {
        if (subMap[sub.id] == false) {
          labels.add('${category.name} › ${sub.name}');
        }
      }
    }
    return labels;
  }
}
