// ============================================================
// FILE: purchase_writes.dart
// Path: lib/presentation/screens/options/oil/purchase_writes.dart
// Ρόλος: Εγγραφή προσθήκης αγοράς πετρελαίου (E174).
// - Καθαρός υπολογισμός μέσω computePurchaseAdd.
// - Παλαιότερη αγορά: get() με timeout 3s (awaitOnlineOutcome) για το
//   ιστορικό· Web + isFromCache → κανένα write.
// - Atomic WriteBatch (αγορά + oil_tank) + awaitWriteOutcome 3s.
// ============================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import 'package:family_economy/core/utils/write_outcome.dart';
import 'avg_cost_calculator.dart';
import 'tank_calculations.dart';
import 'tank_settings.dart';

/// Αποτέλεσμα προσθήκης αγοράς προς την κάρτα.
class PurchaseSaveResult {
  final WriteOutcome outcome;
  final bool isOlderPurchase;
  final double newHeight;
  final double newAvgCostPerLiter;
  final double newLitersAtLastPurchase;
  final double previousHeight;

  const PurchaseSaveResult({
    required this.outcome,
    required this.isOlderPurchase,
    required this.newHeight,
    required this.newAvgCostPerLiter,
    required this.newLitersAtLastPurchase,
    required this.previousHeight,
  });
}

typedef SavePurchaseCallback =
    Future<PurchaseSaveResult?> Function({
      required String userId,
      required DateTime purchaseDate,
      required double pricePerLiter,
      required double liters,
      required double existingPrice,
      required void Function(Object error) onLateError,
    });

OilPurchase purchaseFromDoc(
  QueryDocumentSnapshot<Map<String, dynamic>> doc,
) {
  final data = doc.data();
  final rawDate = data['purchase_date'];
  DateTime? date;
  if (rawDate is String) {
    date = DateTime.tryParse(rawDate);
  } else if (rawDate is Timestamp) {
    date = rawDate.toDate();
  }
  return OilPurchase(
    id: doc.id,
    purchaseDate: date,
    liters: (data['liters'] as num).toDouble(),
    pricePerLiter: (data['price_per_liter'] as num).toDouble(),
  );
}

/// E174: προσθήκη αγοράς με atomic batch (αγορά + oil_tank).
///
/// Επιστρέφει `null` όταν δεν στάλθηκε τίποτα (π.χ. αποτυχία ανάγνωσης
/// ιστορικού για παλαιότερη αγορά ή Web cache). Η κάρτα δείχνει τότε
/// `actionError('καταχώρησης αγοράς')` και κρατά τη φόρμα συμπληρωμένη.
Future<PurchaseSaveResult?> savePurchaseAdd({
  FirebaseFirestore? firestore,
  required String userId,
  required TankSettings settings,
  required TankCalculator calculator,
  required bool hasOilTankDoc,
  required DateTime purchaseDate,
  required double pricePerLiter,
  required double liters,
  required double existingPrice,
  required void Function(Object error) onLateError,
}) async {
  final db = firestore ?? FirebaseFirestore.instance;
  final userRef = db.collection('users').doc(userId);
  final purchaseRef = userRef.collection('oil_purchases').doc();
  final older = isOlderPurchaseDay(purchaseDate, settings.lastPurchaseDate);

  List<OilPurchase>? purchasesAfter;
  if (older) {
    QuerySnapshot<Map<String, dynamic>>? snapshot;
    try {
      snapshot = await awaitOnlineOutcome(
        userRef
            .collection('oil_purchases')
            .orderBy('purchase_date', descending: true)
            .get(),
        timeout: const Duration(seconds: 3),
      );
    } catch (_) {
      return null;
    }
    if (snapshot == null) return null;
    if (kIsWeb && snapshot.metadata.isFromCache) return null;
    try {
      final before = snapshot.docs.map(purchaseFromDoc).toList();
      purchasesAfter = [
        ...before,
        OilPurchase(
          id: purchaseRef.id,
          purchaseDate: purchaseDate,
          liters: liters,
          pricePerLiter: pricePerLiter,
        ),
      ];
    } catch (_) {
      return null;
    }
  }

  final result = computePurchaseAdd(
    currentHeight: settings.currentHeight,
    currentLiters: calculator.volumeFromHeight(settings.currentHeight),
    litersAtLastPurchase: settings.litersAtLastPurchase,
    lastPurchaseDate: settings.lastPurchaseDate,
    calculator: calculator,
    purchaseDate: purchaseDate,
    liters: liters,
    pricePerLiter: pricePerLiter,
    existingPrice: existingPrice,
    purchases: purchasesAfter,
  );

  final batch = db.batch();
  batch.set(purchaseRef, {
    'purchase_date': purchaseDate.toUtc().toIso8601String(),
    'price_per_liter': pricePerLiter,
    'liters': liters,
    'created_at': FieldValue.serverTimestamp(),
  });

  final tankRef = userRef.collection('settings').doc('oil_tank');
  if (result.isOlderPurchase) {
    if (hasOilTankDoc) {
      batch.set(tankRef, {
        'avg_cost_per_liter': result.newAvgCostPerLiter,
        'updated_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } else {
      final createMap = settings
          .withComputedFields(
            avgCostPerLiter: result.newAvgCostPerLiter,
            litersAtLastPurchase: result.newLitersAtLastPurchase,
            lastPurchaseDate: result.newLastPurchaseDate,
          )
          .toMap();
      batch.set(tankRef, createMap, SetOptions(merge: true));
    }
  } else {
    final updatedSettings = settings.copyWith(
      currentHeight: result.newHeight,
      avgCostPerLiter: result.newAvgCostPerLiter,
      litersAtLastPurchase: result.newLitersAtLastPurchase,
      lastPurchaseDate: result.newLastPurchaseDate,
    );
    batch.set(tankRef, updatedSettings.toMap(), SetOptions(merge: true));
  }

  final outcome = await awaitWriteOutcome(
    batch.commit(),
    timeout: const Duration(seconds: 3),
    onLateError: onLateError,
  );

  return PurchaseSaveResult(
    outcome: outcome,
    isOlderPurchase: result.isOlderPurchase,
    newHeight: result.newHeight,
    newAvgCostPerLiter: result.newAvgCostPerLiter,
    newLitersAtLastPurchase: result.newLitersAtLastPurchase,
    previousHeight: settings.currentHeight,
  );
}
