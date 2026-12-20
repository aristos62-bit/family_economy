// ============================================================
// FILE: report_reference_lookups.dart
// Path: lib/presentation/screens/stats/report_reference_lookups.dart
// Ρόλος: Κοινός adapter providers → callbacks για το
// TransactionReferencePolicy.resolveReportReferences (stats_page &
// tag_stats_page).
// - Χωρίς επιχειρησιακή λογική: μόνο χάρτης lookups από τους providers.
// - Οι κανόνες (ids, orphan labels/flags, χωρίς υποκατηγορία) μένουν στο
//   καθαρό TransactionReferencePolicy (E120/E157).
// ============================================================

import 'package:family_economy/core/utils/transaction_reference_policy.dart';
import 'package:family_economy/providers/accounts_provider.dart';
import 'package:family_economy/providers/categories_provider.dart';

/// Επίλυση πεδίων αναφοράς μιας κίνησης report από τους τοπικούς καταλόγους.
typedef ReportReferenceResolver =
    TransactionReportReferenceFields Function({
      required String rawAccountId,
      required String? rawCategoryId,
      required String? rawSubcategoryId,
    });

/// Δημιουργεί έναν resolver (τα closures φτιάχνονται μία φορά ανά αναφορά)
/// που καλεί το καθαρό `TransactionReferencePolicy.resolveReportReferences`.
ReportReferenceResolver buildReportReferenceResolver({
  required AccountsProvider accounts,
  required CategoriesProvider categories,
}) {
  ({String id, String name})? accountLookup(String id) {
    final acc = accounts.getAccountByUuid(id);
    return acc == null ? null : (id: acc.uuid, name: acc.name);
  }

  String? categoryNameLookup(String id) =>
      categories.getCategoryByUuid(id)?.name;

  ({String name, bool deleted, bool hidden})? subcategoryLookup(
    String catId,
    String subId,
  ) {
    final sub = categories.findSubcategoryByUuid(catId, subId);
    return sub == null
        ? null
        : (name: sub.name, deleted: sub.deleted, hidden: sub.hidden);
  }

  return ({
    required rawAccountId,
    required rawCategoryId,
    required rawSubcategoryId,
  }) => TransactionReferencePolicy.resolveReportReferences(
    rawAccountId: rawAccountId,
    rawCategoryId: rawCategoryId,
    rawSubcategoryId: rawSubcategoryId,
    accountLookup: accountLookup,
    categoryNameLookup: categoryNameLookup,
    subcategoryLookup: subcategoryLookup,
  );
}
