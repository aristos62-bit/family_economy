// ============================================================
// FILE: avg_cost_calculator.dart
// Path: lib/presentation/screens/options/oil/avg_cost_calculator.dart
// Ρόλος: Καθαρός υπολογισμός των 3 πεδίων oil_tank (E169/E177/E174).
// - Κοινή computeTankFields για edit/delete (δέχεται λίστα ΜΕΤΑ την αλλαγή).
// - editLitersDelta μόνο για edit: εφαρμόζει delta αν η αγορά ήταν νεότερη
//   πριν ή είναι νεότερη μετά την αλλαγή (tie-break: id φθίνουσα).
// - deleteLitersDelta για delete: -liters αν η αγορά είναι η νεότερη (E173).
// - computePurchaseAdd για προσθήκη αγοράς: νέα/ίδια ημέρα αλλάζει στάθμη,
//   παλαιότερη ημέρα μόνο ιστορικό + μέσο κόστος (E174).
// - Καμία κλήση Firestore/Flutter.
// ============================================================

import 'tank_calculations.dart';

/// Αγορά πετρελαίου όπως χρειάζεται για τους υπολογισμούς.
class OilPurchase {
  final String id;
  final DateTime? purchaseDate;
  final double liters;
  final double pricePerLiter;

  const OilPurchase({
    required this.id,
    required this.purchaseDate,
    required this.liters,
    required this.pricePerLiter,
  });
}

/// Τα 3 υπολογισμένα πεδία του `settings/oil_tank`.
class OilTankFields {
  final double avgCostPerLiter;
  final double litersAtLastPurchase;
  final DateTime? lastPurchaseDate;

  const OilTankFields({
    required this.avgCostPerLiter,
    required this.litersAtLastPurchase,
    required this.lastPurchaseDate,
  });
}

/// Ταξινόμηση: `purchase_date` φθίνουσα, null ημερομηνίες στο τέλος,
/// ισοπαλία → `id` φθίνουσα (όπως το `orderBy('purchase_date',
/// descending: true)` του ιστορικού).
int _comparePurchases(OilPurchase a, OilPurchase b) {
  final ad = a.purchaseDate;
  final bd = b.purchaseDate;
  if (ad == null && bd != null) return 1;
  if (ad != null && bd == null) return -1;
  if (ad != null && bd != null) {
    final byDate = bd.compareTo(ad);
    if (byDate != 0) return byDate;
  }
  return b.id.compareTo(a.id);
}

List<OilPurchase> _sorted(Iterable<OilPurchase> purchases) =>
    [...purchases]..sort(_comparePurchases);

/// Υπολογίζει liters_at_last_purchase, avg_cost_per_liter και
/// last_purchase_date από τη λίστα **μετά** την αλλαγή (edit ή delete).
///
/// [litersDelta] εφαρμόζεται μόνο στο `liters_at_last_purchase` (delta,
/// με clamp σε [0, capacity]· 0 αν η λίστα είναι κενή). Το μέσο κόστος και
/// η τελευταία ημερομηνία υπολογίζονται πάντα από την ταξινομημένη λίστα.
OilTankFields computeTankFields({
  required Iterable<OilPurchase> purchases,
  required double currentLiters,
  required double litersDelta,
  required double capacity,
}) {
  final sorted = _sorted(purchases);

  double litersAtLast = currentLiters + litersDelta;
  if (litersAtLast < 0) litersAtLast = 0;
  if (capacity > 0 && litersAtLast > capacity) litersAtLast = capacity;
  if (sorted.isEmpty) litersAtLast = 0;

  double remaining = litersAtLast;
  double takenLiters = 0;
  double takenCost = 0;
  double totalLiters = 0;
  double totalCost = 0;

  for (final purchase in sorted) {
    totalLiters += purchase.liters;
    totalCost += purchase.liters * purchase.pricePerLiter;

    if (remaining > 0) {
      final take = purchase.liters < remaining
          ? purchase.liters
          : remaining;
      takenLiters += take;
      takenCost += take * purchase.pricePerLiter;
      remaining -= take;
    }
  }

  final avg = takenLiters > 0
      ? takenCost / takenLiters
      : (totalLiters > 0 ? totalCost / totalLiters : 0.0);

  return OilTankFields(
    avgCostPerLiter: avg,
    litersAtLastPurchase: litersAtLast,
    lastPurchaseDate: sorted.isEmpty ? null : sorted.first.purchaseDate,
  );
}

/// Delta λίτρων για edit. Επιστρέφει `null` αν το [docId] δεν υπάρχει στη
/// λίστα [before] (η αγορά δεν υπάρχει στη cache → κανένα write).
///
/// Εφαρμόζεται `newLiters - oldLiters` όταν η αγορά ήταν η νεότερη πριν ή
/// είναι η νεότερη μετά την αλλαγή (E177). Αλλιώς 0.
double? editLitersDelta(
  List<OilPurchase> before,
  String docId,
  DateTime newDate,
  double newLiters,
) {
  final index = before.indexWhere((purchase) => purchase.id == docId);
  if (index < 0) return null;

  final old = before[index];
  final latestBeforeId = before.isEmpty ? null : _sorted(before).first.id;

  final after = [...before];
  after[index] = OilPurchase(
    id: old.id,
    purchaseDate: newDate,
    liters: newLiters,
    pricePerLiter: old.pricePerLiter,
  );
  final latestAfterId = _sorted(after).first.id;

  if (docId != latestBeforeId && docId != latestAfterId) return 0;
  return newLiters - old.liters;
}

/// Delta λίτρων για delete (E173). Επιστρέφει `null` αν το [docId] δεν
/// υπάρχει στη λίστα [before].
///
/// Εφαρμόζεται `-liters` μόνο όταν η αγορά είναι η νεότερη (ίδια ταξινόμηση
/// με το ιστορικό: `purchase_date` φθίνουσα, tie-break `id` φθίνουσα).
double? deleteLitersDelta(List<OilPurchase> before, String docId) {
  final index = before.indexWhere((purchase) => purchase.id == docId);
  if (index < 0) return null;
  final latestId = _sorted(before).first.id;
  return latestId == docId ? -before[index].liters : 0;
}

/// Αποτέλεσμα υπολογισμού προσθήκης αγοράς (E174).
class PurchaseAddResult {
  final double newHeight;
  final double newAvgCostPerLiter;
  final double newLitersAtLastPurchase;
  final DateTime? newLastPurchaseDate;
  final bool isOlderPurchase;

  const PurchaseAddResult({
    required this.newHeight,
    required this.newAvgCostPerLiter,
    required this.newLitersAtLastPurchase,
    required this.newLastPurchaseDate,
    required this.isOlderPurchase,
  });
}

/// Σύγκριση ανά ημερομηνία (τοπική ώρα): `true` μόνο αν η [purchaseDate]
/// είναι αυστηρά παλαιότερη ημέρα από την [lastPurchaseDate].
///
/// Το date picker δίνει ώρα 00:00, οπότε η σύγκριση ώρας θα έκανε μια
/// αγορά της ίδιας ημέρας να φαίνεται παλαιότερη.
bool isOlderPurchaseDay(DateTime purchaseDate, DateTime? lastPurchaseDate) {
  if (lastPurchaseDate == null) return false;
  final p = purchaseDate.toLocal();
  final l = lastPurchaseDate.toLocal();
  final pDay = DateTime(p.year, p.month, p.day);
  final lDay = DateTime(l.year, l.month, l.day);
  return pDay.isBefore(lDay);
}

/// Υπολογίζει τα πεδία προσθήκης αγοράς (E174).
///
/// - Νέα/ίδια ημέρα: αλλάζει στάθμη, λίτρα και μέσο κόστος με τον υπάρχοντα
///   τύπο (κρατά το legacy απόθεμα μέσω [existingPrice]).
/// - Παλαιότερη ημέρα: μόνο ιστορικό + μέσο κόστος· στάθμη, λίτρα και
///   ημερομηνία δεν αλλάζουν. Το μέσο κόστος βγαίνει από [computeTankFields]
///   με τη λίστα [purchases] ΜΕΤΑ την προσθήκη.
PurchaseAddResult computePurchaseAdd({
  required double currentHeight,
  required double currentLiters,
  required double litersAtLastPurchase,
  required DateTime? lastPurchaseDate,
  required TankCalculator calculator,
  required DateTime purchaseDate,
  required double liters,
  required double pricePerLiter,
  required double existingPrice,
  Iterable<OilPurchase>? purchases,
}) {
  if (isOlderPurchaseDay(purchaseDate, lastPurchaseDate)) {
    final fields = computeTankFields(
      purchases: purchases ?? const [],
      currentLiters: litersAtLastPurchase,
      litersDelta: 0,
      capacity: calculator.capacity,
    );
    return PurchaseAddResult(
      newHeight: currentHeight,
      newAvgCostPerLiter: fields.avgCostPerLiter,
      newLitersAtLastPurchase: litersAtLastPurchase,
      newLastPurchaseDate: lastPurchaseDate,
      isOlderPurchase: true,
    );
  }

  final totalLiters = currentLiters + liters;
  final newAvgCost = totalLiters > 0
      ? (currentLiters * existingPrice + liters * pricePerLiter) / totalLiters
      : pricePerLiter;
  final capacity = calculator.capacity;
  final cappedTotal = capacity > 0
      ? totalLiters.clamp(0.0, capacity)
      : totalLiters;
  return PurchaseAddResult(
    newHeight: calculator.heightFromVolume(cappedTotal),
    newAvgCostPerLiter: newAvgCost,
    newLitersAtLastPurchase: cappedTotal,
    newLastPurchaseDate: purchaseDate,
    isOlderPurchase: false,
  );
}
