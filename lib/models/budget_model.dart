// ============================================================
// FILE: budget_model.dart
// Path: lib/models/budget_model.dart
// Ρόλος: Budget model class matching EXACT Firestore schema
// ============================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:family_economy/core/utils/calendar_date_policy.dart';
import 'package:family_economy/core/utils/subcategory_policy.dart';
import 'package:family_economy/providers/transactions_provider.dart';

class BudgetModel {
  final String uuid;
  final String userId;
  final String? name;
  final String budgetType; // 'subcategory' | 'category' | 'total'
  final String? categoryId; // nullable for total budgets
  final String? subcategoryId; // nullable for category-level budgets
  final String? accountId; // nullable = all accounts
  // E149: scope που αποτυπώνει την επιλογή του stats4 (null = χωρίς περιορισμό).
  // `includedAccountIds`: μόνο κινήσεις αυτών των λογαριασμών.
  // `includedSubcategoryIds`: μόνο για budget κατηγορίας· μόνο αυτές οι
  // υποκατηγορίες (εξαιρεί και «χωρίς υποκατηγορία»). Κενή λίστα → null.
  final List<String>? includedAccountIds;
  final List<String>? includedSubcategoryIds;
  final String periodType; // 'monthly' | 'weekly' | 'yearly' | 'custom'
  final DateTime startDate;
  final DateTime endDate;
  final double amount;
  final String currency;
  final int alertThreshold; // percentage (0-100)
  final bool allowOverspend;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String lastModifiedDeviceId;
  final bool deleted;

  BudgetModel({
    required this.uuid,
    required this.userId,
    this.name,
    required this.budgetType,
    this.categoryId,
    this.subcategoryId,
    this.accountId,
    List<String>? includedAccountIds,
    List<String>? includedSubcategoryIds,
    required this.periodType,
    required this.startDate,
    required this.endDate,
    required this.amount,
    this.currency = 'EUR',
    this.alertThreshold = 80,
    this.allowOverspend = true,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
    this.lastModifiedDeviceId = '',
    this.deleted = false,
  })  : includedAccountIds = normalizeIdList(includedAccountIds),
        includedSubcategoryIds = normalizeIdList(includedSubcategoryIds);

  /// E149: καθαρισμός λίστας ids· κενή (ή null) → null = «χωρίς περιορισμό».
  ///
  /// Αφαιρεί κενά/whitespace, διπλότυπα και το εσωτερικό κλειδί «χωρίς
  /// υποκατηγορία» (`__none__`), και ταξινομεί για ντετερμινιστικό
  /// fingerprint/σύγκριση.
  static List<String>? normalizeIdList(Iterable<String>? ids) {
    if (ids == null) return null;
    final cleaned = ids
        .map((id) => id.trim())
        .where(
          (id) =>
              id.isNotEmpty && id != SubcategoryPolicy.withoutSubcategoryKey,
        )
        .toSet()
        .toList()
      ..sort();
    return cleaned.isEmpty ? null : cleaned;
  }

  // ============================================================
  // GETTERS
  // ============================================================

  bool get isSubcategoryBudget => budgetType == 'subcategory';
  bool get isCategoryBudget => budgetType == 'category';
  bool get isTotalBudget => budgetType == 'total';
  bool get isAllAccounts => accountId == null;

  // ============================================================
  // FIRESTORE CONVERSION
  // ============================================================

  factory BudgetModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return BudgetModel(
      uuid: doc.id,
      userId: data['user_id'] as String,
      name: data['name'] as String?,
      budgetType: data['budget_type'] as String? ?? 'category',
      categoryId: data['category_id'] as String?,
      subcategoryId: data['subcategory_id'] as String?,
      accountId: data['account_id'] as String?,
      includedAccountIds: _parseIdList(data['included_account_ids']),
      includedSubcategoryIds: _parseIdList(data['included_subcategory_ids']),
      periodType: data['period_type'] as String? ?? 'monthly',
      startDate: _parseDate(data['start_date']),
      endDate: _parseDate(data['end_date']),
      amount: (data['amount'] as num).toDouble(),
      currency: data['currency'] as String? ?? 'EUR',
      alertThreshold: data['alert_threshold'] as int? ?? 80,
      allowOverspend: data['allow_overspend'] as bool? ?? true,
      isActive: data['is_active'] as bool? ?? true,
      createdAt: _parseTimestamp(data['created_at']),
      updatedAt: _parseTimestamp(data['updated_at']),
      lastModifiedDeviceId: data['last_modified_device_id'] as String? ?? '',
      deleted: data['deleted'] as bool? ?? false,
    );
  }

  static List<String>? _parseIdList(dynamic value) {
    if (value is! List) return null;
    return value.whereType<String>().toList();
  }

  static DateTime _parseDate(dynamic value) {
    if (value == null) return DateTime.now();
    if (value is Timestamp) return value.toDate();
    if (value is String) {
      try {
        return DateTime.parse(value);
      } catch (_) {
        return DateTime.now();
      }
    }
    return DateTime.now();
  }

  static DateTime _parseTimestamp(dynamic value) {
    if (value == null) return DateTime.now();
    if (value is Timestamp) return value.toDate();
    if (value is String) {
      try {
        return DateTime.parse(value);
      } catch (_) {
        return DateTime.now();
      }
    }
    return DateTime.now();
  }

  /// [forCreate] = true μόνο όταν το doc δημιουργείται για πρώτη φορά:
  /// οι κανόνες απαιτούν `created_at` στο create και το απαγορεύουν στο
  /// update, ενώ το `SetOptions(merge: true)` δεν ξεχωρίζει create/update.
  Map<String, dynamic> toMap({bool forCreate = false}) {
    return {
      'user_id': userId,
      'name': name,
      'budget_type': budgetType,
      'category_id': categoryId,
      'subcategory_id': subcategoryId,
      'account_id': accountId,
      // E149: μόνο όταν υπάρχει scope (merge-safe για παλιά docs).
      if (includedAccountIds != null)
        'included_account_ids': includedAccountIds,
      if (includedSubcategoryIds != null)
        'included_subcategory_ids': includedSubcategoryIds,
      'period_type': periodType,
      'start_date': startDate.toIso8601String().split('T')[0], // YYYY-MM-DD
      'end_date': endDate.toIso8601String().split('T')[0],
      'amount': amount,
      'currency': currency,
      'alert_threshold': alertThreshold,
      'allow_overspend': allowOverspend,
      'is_active': isActive,
      if (forCreate) 'created_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
      'last_modified_device_id': lastModifiedDeviceId,
      'deleted': deleted,
    };
  }

  // ============================================================
  // COPY WITH
  // ============================================================

  BudgetModel copyWith({
    String? uuid,
    String? userId,
    String? name,
    String? budgetType,
    String? categoryId,
    String? subcategoryId,
    String? accountId,
    List<String>? includedAccountIds,
    List<String>? includedSubcategoryIds,
    String? periodType,
    DateTime? startDate,
    DateTime? endDate,
    double? amount,
    String? currency,
    int? alertThreshold,
    bool? allowOverspend,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? lastModifiedDeviceId,
    bool? deleted,
  }) {
    return BudgetModel(
      uuid: uuid ?? this.uuid,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      budgetType: budgetType ?? this.budgetType,
      categoryId: categoryId ?? this.categoryId,
      subcategoryId: subcategoryId ?? this.subcategoryId,
      accountId: accountId ?? this.accountId,
      includedAccountIds: includedAccountIds ?? this.includedAccountIds,
      includedSubcategoryIds:
          includedSubcategoryIds ?? this.includedSubcategoryIds,
      periodType: periodType ?? this.periodType,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      amount: amount ?? this.amount,
      currency: currency ?? this.currency,
      alertThreshold: alertThreshold ?? this.alertThreshold,
      allowOverspend: allowOverspend ?? this.allowOverspend,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      lastModifiedDeviceId: lastModifiedDeviceId ?? this.lastModifiedDeviceId,
      deleted: deleted ?? this.deleted,
    );
  }

  /// E136: μεταφέρει μια διατηρημένη εγγραφή στη νέα ταυτότητα ομάδας.
  ///
  /// Σε αντίθεση με το [copyWith], επιτρέπει ρητό `null` σε `name`/`accountId`
  /// και κανονικοποιεί τις ημερομηνίες σε ημερολογιακή ημέρα (χωρίς ώρα).
  /// Διατηρεί uuid, τύπο/ποσό, κατηγορία/υποκατηγορία, scope (E149),
  /// createdAt και flags.
  ///
  /// Με [clearAccountScope] αφαιρείται το scope λογαριασμών (π.χ. όταν η
  /// ομάδα αλλάζει ρητά λογαριασμό στην επεξεργασία).
  BudgetModel withGroupIdentity({
    required String? name,
    required String? accountId,
    required String periodType,
    required DateTime startDate,
    required DateTime endDate,
    required DateTime updatedAt,
    bool clearAccountScope = false,
  }) {
    return BudgetModel(
      uuid: uuid,
      userId: userId,
      name: name,
      budgetType: budgetType,
      categoryId: categoryId,
      subcategoryId: subcategoryId,
      accountId: accountId,
      includedAccountIds: clearAccountScope ? null : includedAccountIds,
      includedSubcategoryIds: includedSubcategoryIds,
      periodType: periodType,
      startDate: CalendarDatePolicy.dateOnly(startDate),
      endDate: CalendarDatePolicy.dateOnly(endDate),
      amount: amount,
      currency: currency,
      alertThreshold: alertThreshold,
      allowOverspend: allowOverspend,
      isActive: isActive,
      createdAt: createdAt,
      updatedAt: updatedAt,
      lastModifiedDeviceId: lastModifiedDeviceId,
      deleted: deleted,
    );
  }

  /// Ελέγχει αν μια συναλλαγή αντιστοιχεί σε αυτόν τον προϋπολογισμό
  /// (ημερομηνία, λογαριασμός, budget type, scope E149).
  /// ΔΕΝ ελέγχει income/expense/transfer — o caller κάνει skip.
  bool matchesTransaction(TransactionModel tx) {
    // E101: το άνω όριο ακολουθεί το Firestore query
    // (`date < endDate + 1 ημέρα`) → περιλαμβάνει ΟΛΗ την endDate (π.χ. 23:59).
    // E140: ημερολογιακή επόμενη ημέρα (όχι +24 ώρες, που σπάει σε DST).
    final endExclusive = CalendarDatePolicy.dayAfter(endDate);
    if (tx.date.isBefore(startDate) || !tx.date.isBefore(endExclusive)) {
      return false;
    }
    if (accountId != null && tx.accountId != accountId) return false;
    // E149: scope λογαριασμών (τομή με το accountId αν υπάρχουν και τα δύο).
    final accountScope = includedAccountIds;
    if (accountScope != null && !accountScope.contains(tx.accountId)) {
      return false;
    }
    if (isTotalBudget) return true;
    if (isSubcategoryBudget) return tx.categoryId == categoryId && tx.subcategoryId == subcategoryId;
    if (isCategoryBudget) {
      if (tx.categoryId != categoryId) return false;
      // E149: scope υποκατηγοριών — εξαιρεί και «χωρίς υποκατηγορία»
      // (συνεπές με E114/AUD-060 για μερική επιλογή).
      final subScope = includedSubcategoryIds;
      if (subScope == null) return true;
      final subId = tx.subcategoryId;
      return subId != null && subScope.contains(subId);
    }
    return false;
  }
}