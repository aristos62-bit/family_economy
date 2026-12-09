// ============================================================
// FILE: categories_provider.dart
// Path: lib/providers/categories_provider.dart
// Ρόλος: Real-time Firestore listener για κατηγορίες + υποκατηγορίες
// VERSION: Added firstLoad readiness (proper provider architecture)
// ============================================================

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:family_economy/core/utils/debug_config.dart';
import 'package:family_economy/core/utils/subcategory_policy.dart';
import 'package:family_economy/core/utils/transaction_reference_policy.dart';
import 'package:family_economy/core/utils/write_outcome.dart';

class CategoryModel {
  final String uuid;
  final String userId;
  final String name;
  final String type;
  final int? iconIndex;
  final String? color;
  final bool isSystem;
  final bool hidden;
  final int displayOrder;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool deleted;

  CategoryModel({
    required this.uuid,
    required this.userId,
    required this.name,
    required this.type,
    this.iconIndex,
    this.color,
    required this.isSystem,
    required this.hidden,
    required this.displayOrder,
    required this.createdAt,
    required this.updatedAt,
    required this.deleted,
  });

  factory CategoryModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return CategoryModel(
      uuid: doc.id,
      userId: data['user_id'] as String,
      name: data['name'] as String,
      type: data['type'] as String,
      iconIndex: data['icon_index'] as int?,
      color: data['color'] as String?,
      isSystem: data['is_system'] as bool? ?? false,
      hidden: data['hidden'] as bool? ?? false,
      displayOrder: data['display_order'] as int? ?? 0,
      createdAt: _parseTimestamp(data['created_at']),
      updatedAt: _parseTimestamp(data['updated_at']),
      deleted: data['deleted'] as bool? ?? false,
    );
  }

  static DateTime _parseTimestamp(dynamic value) {
    if (value == null) return DateTime.now();
    if (value is Timestamp) return value.toDate();
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    return DateTime.now();
  }

  Map<String, dynamic> toMap() {
    return {
      'user_id': userId,
      'name': name,
      'type': type,
      'icon_index': iconIndex,
      'color': color,
      'is_system': isSystem,
      'hidden': hidden,
      'display_order': displayOrder,
      'created_at': Timestamp.fromDate(createdAt),
      'updated_at': Timestamp.fromDate(updatedAt),
      'deleted': deleted,
    };
  }
}

class SubcategoryModel {
  final String uuid;
  final String userId;
  final String categoryId;
  final String name;
  final int? iconIndex;
  final String? color;
  final bool isSystem;
  final bool hidden;
  final int displayOrder;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool deleted;

  SubcategoryModel({
    required this.uuid,
    required this.userId,
    required this.categoryId,
    required this.name,
    this.iconIndex,
    this.color,
    required this.isSystem,
    required this.hidden,
    required this.displayOrder,
    required this.createdAt,
    required this.updatedAt,
    required this.deleted,
  });

  factory SubcategoryModel.fromFirestore(
      DocumentSnapshot doc,
      String categoryId,
      ) {
    final data = doc.data() as Map<String, dynamic>;

    return SubcategoryModel(
      uuid: doc.id,
      userId: data['user_id'] as String,
      categoryId: categoryId,
      name: data['name'] as String,
      iconIndex: data['icon_index'] as int?,
      color: data['color'] as String?,
      isSystem: data['is_system'] as bool? ?? false,
      hidden: data['hidden'] as bool? ?? false,
      displayOrder: data['display_order'] as int? ?? 0,
      createdAt: _parseTimestamp(data['created_at']),
      updatedAt: _parseTimestamp(data['updated_at']),
      deleted: data['deleted'] as bool? ?? false,
    );
  }

  static DateTime _parseTimestamp(dynamic value) {
    if (value == null) return DateTime.now();
    if (value is Timestamp) return value.toDate();
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    return DateTime.now();
  }

  Map<String, dynamic> toMap() {
    return {
      'user_id': userId,
      'category_id': categoryId,
      'name': name,
      'icon_index': iconIndex,
      'color': color,
      'is_system': isSystem,
      'hidden': hidden,
      'display_order': displayOrder,
      'created_at': Timestamp.fromDate(createdAt),
      'updated_at': Timestamp.fromDate(updatedAt),
      'deleted': deleted,
    };
  }
}

/// Έκβαση της εξασφάλισης πραγματικής default υποκατηγορίας (AUD-061).
enum DefaultSubcategoryOutcome {
  created,
  restored,
  existing,
  denied,
  failed,
  notLoaded,
}

/// Αποτέλεσμα με το μοντέλο (όταν υπάρχει) και την έκβαση για σωστό μήνυμα.
class DefaultSubcategoryResult {
  final SubcategoryModel? model;
  final DefaultSubcategoryOutcome outcome;

  const DefaultSubcategoryResult({required this.outcome, this.model});

  bool get isSuccess => model != null;
}

class CategoriesProvider extends ChangeNotifier {
  final String userId;

  StreamSubscription<QuerySnapshot>? _categoriesSubscription;
  final Map<String, StreamSubscription<QuerySnapshot>>
  _subcategoriesSubscriptions = {};

  final List<CategoryModel> _categories = [];
  final Map<String, List<SubcategoryModel>> _subcategoriesByCategory = {};

  bool _isLoading = true;
  String? _error;

  bool _categoriesLoaded = false;
  bool get hasCategoriesLoaded => _categoriesLoaded;

  bool _disposed = false;

  bool _subcategoriesLoaded = false;
  bool get hasSubcategoriesLoaded => _subcategoriesLoaded;

  /// AUD-061: φόρτωση **της συγκεκριμένης** κατηγορίας.
  ///
  /// Δεν συνδυάζεται με το global [_subcategoriesLoaded]: εκείνο γίνεται true
  /// μόλις φτάσει το πρώτο snapshot οποιασδήποτε κατηγορίας.
  bool hasSubcategoriesLoadedFor(String categoryUuid) =>
      _subcategoriesByCategory.containsKey(categoryUuid);

  // ============================================================
  // ✅ NEW: firstLoad readiness (complete after first snapshot OR error/early-exit)
  // ============================================================
  final Completer<void> _firstLoadCompleter = Completer<void>();
  bool _firstLoadSignaled = false;

  Future<void> get firstLoad => _firstLoadCompleter.future;

  void _signalFirstLoadIfNeeded() {
    if (_firstLoadSignaled) return;
    _firstLoadSignaled = true;
    if (!_firstLoadCompleter.isCompleted) {
      _firstLoadCompleter.complete();
    }
  }

  CategoriesProvider({required this.userId}) {
    _initListener();
  }

  // ============================================================
  // GETTERS
  // ============================================================

  List<CategoryModel> get allCategories {
    final filtered = _categories.where((c) => !c.deleted && !c.hidden).toList();
    filtered.sort((a, b) => a.displayOrder.compareTo(b.displayOrder));
    return filtered;
  }

  List<CategoryModel> getCategoriesByType(String type) {
    return allCategories.where((c) => c.type == type).toList();
  }

  List<SubcategoryModel> getSubcategoriesForCategory(String categoryUuid) {
    final subs = _subcategoriesByCategory[categoryUuid]
        ?.where((s) => !s.deleted && !s.hidden)
        .toList() ??
        <SubcategoryModel>[];
    subs.sort((a, b) => a.displayOrder.compareTo(b.displayOrder));
    return subs;
  }

  bool get isLoading => _isLoading;
  String? get error => _error;

  // ============================================================
  // INIT
  // ============================================================


  void _initListener() {
    final uid = userId.trim();

    // ✅ Guard: αν για κάποιο λόγο φτιαχτεί provider χωρίς uid, μην ξεκινήσεις listeners
    if (uid.isEmpty) {
      _categoriesLoaded = true;
      _isLoading = false;
      _error = 'Missing userId for CategoriesProvider';
      DebugConfig.print('⚠️ CategoriesProvider: missing userId, listener not started');
      notifyListeners();

      // ✅ μην μπλοκάρεις το UI (charts/firstLoad)
      _signalFirstLoadIfNeeded();
      return;
    }

    _categoriesSubscription = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('categories')
        .where('deleted', isEqualTo: false)
        .snapshots()
        .listen(
      _onCategoriesChanged,
      onError: _onError,
    );
    DebugConfig.print('→ CategoriesProvider: listener (FILTERED: deleted=false) initialized for userId=$userId');
  }


  // ============================================================
  // LISTENERS
  // ============================================================

  void _onCategoriesChanged(QuerySnapshot snapshot) {
    if (_disposed) return;

    try {
      _categories.clear();
      _categories.addAll(
        snapshot.docs.map((doc) => CategoryModel.fromFirestore(doc)),
      );

      // ✅ Active (visible) categories set
      final activeCategoryIds = <String>{};
      for (final category in _categories) {
        if (!category.deleted && !category.hidden) {
          activeCategoryIds.add(category.uuid);
        }
      }

      // ✅ Start / refresh listeners for active categories
      for (final categoryId in activeCategoryIds) {
        if (_disposed) return;
        _listenToSubcategories(categoryId);
      }

      // ✅ Stop listeners for categories that are no longer active
      final existingListenerIds = _subcategoriesSubscriptions.keys.toList();
      for (final categoryId in existingListenerIds) {
        if (!activeCategoryIds.contains(categoryId)) {
          _subcategoriesSubscriptions[categoryId]?.cancel();
          _subcategoriesSubscriptions.remove(categoryId);
          _subcategoriesByCategory.remove(categoryId);

          DebugConfig.print('TP 🔇 stopped subcategories listener for category=$categoryId');
        }
      }

      _isLoading = false;
      _error = null;
      _categoriesLoaded = true;
      notifyListeners();

      DebugConfig.print(
        '✅ Categories loaded: ${_categories.length} (active: ${activeCategoryIds.length})',
      );

      // ✅ IMPORTANT: first snapshot arrived
      _signalFirstLoadIfNeeded();
    } catch (e) {
      DebugConfig.print('🔴 Error parsing categories: $e');
      _error = 'Αποτυχία φόρτωσης κατηγοριών. Δοκιμάστε ξανά.';
      _categoriesLoaded = true;
      _isLoading = false;
      notifyListeners();

      // ✅ IMPORTANT: do not block charts forever
      _signalFirstLoadIfNeeded();
    }
  }

  void _listenToSubcategories(String categoryUuid) {
    if (_disposed) return;

    final uid = userId.trim();
    if (uid.isEmpty) return;

    _subcategoriesSubscriptions[categoryUuid]?.cancel();

    _subcategoriesSubscriptions[categoryUuid] = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('categories')
        .doc(categoryUuid)
        .collection('subcategories')
        .snapshots()
        .listen(
          (snapshot) {
        if (_disposed) return;
        _onSubcategoriesChanged(categoryUuid, snapshot);
      },
      onError: (Object error) async {
        // ✅ Αν έγινε logout/dispose, απλά αγνόησέ το
        if (_disposed) return;

        // ✅ Αν χάσαμε permissions (συνήθως μετά από logout), σταμάτα τον listener
        final msg = error.toString();
        final isPermissionDenied =
            msg.contains('permission-denied') || msg.contains('PERMISSION_DENIED');

        if (isPermissionDenied) {
          DebugConfig.print(
            '⚠️ Subcategories permission-denied για $categoryUuid -> stopping listener',
          );

          try {
            await _subcategoriesSubscriptions[categoryUuid]?.cancel();
          } catch (_) {}

          _subcategoriesSubscriptions.remove(categoryUuid);
          _subcategoriesByCategory.remove(categoryUuid);
          notifyListeners();
          return;
        }

        DebugConfig.print('🔴 Subcategories error for $categoryUuid: $error');
      },
    );
  }

  void _onSubcategoriesChanged(String categoryUuid, QuerySnapshot snapshot) {
    if (_disposed) return;

    try {
      _subcategoriesByCategory[categoryUuid] = snapshot.docs
          .map((doc) => SubcategoryModel.fromFirestore(doc, categoryUuid))
          .toList();

      // ✅ Μόλις λάβουμε τουλάχιστον ΕΝΑ snapshot subcategories,
      // θεωρούμε ότι τα subcategories έχουν φορτώσει (τουλάχιστον αρχικά).
      if (!_subcategoriesLoaded) {
        _subcategoriesLoaded = true;
      }

      notifyListeners();

      DebugConfig.print(
        '✅ Subcategories loaded for $categoryUuid: ${snapshot.docs.length}',
      );
    } catch (e) {
      DebugConfig.print('🔴 Error parsing subcategories for $categoryUuid: $e');
    }
  }

  void _onError(Object error) {
    if (_disposed) return;
    _categoriesLoaded = true;

    final msg = error.toString();
    final isPermissionDenied =
        msg.contains('permission-denied') || msg.contains('PERMISSION_DENIED');

    // ✅ Logout / no permission scenario:
    // σταμάτα listeners για να μην πετάνε συνέχεια errors
    if (isPermissionDenied) {
      DebugConfig.print('⚠️ Categories listener permission-denied -> stopping listeners');

      // stop categories listener
      try {
        _categoriesSubscription?.cancel();
      } catch (_) {}
      _categoriesSubscription = null;

      // stop all subcategory listeners
      for (final sub in _subcategoriesSubscriptions.values) {
        try {
          sub.cancel();
        } catch (_) {}
      }
      _subcategoriesSubscriptions.clear();
      _subcategoriesByCategory.clear();

      _isLoading = false;

      // προαιρετικά: μην “κοκκινίζεις” UI σε logout
      _error = null;

      notifyListeners();

      // ✅ μην μπλοκάρεις charts/firstLoad
      _signalFirstLoadIfNeeded();
      return;
    }

    // ✅ Real error (not permission-denied)
    DebugConfig.print('🔴 Categories listener error: $error');
    _error = 'Αποτυχία φόρτωσης κατηγοριών. Δοκιμάστε ξανά.';
    _isLoading = false;
    notifyListeners();

    // ✅ IMPORTANT: do not block charts forever
    _signalFirstLoadIfNeeded();
  }

  // ============================================================
  // LOOKUPS
  // ============================================================

  CategoryModel? getCategoryByUuid(String uuid) {
    try {
      return allCategories.firstWhere((c) => c.uuid == uuid);
    } catch (_) {
      return null;
    }
  }

  SubcategoryModel? getSubcategoryByUuid(
      String categoryUuid,
      String subcategoryUuid,
      ) {
    try {
      final subs = _subcategoriesByCategory[categoryUuid] ?? [];
      return subs.firstWhere((s) => s.uuid == subcategoryUuid);
    } catch (_) {
      return null;
    }
  }

  // ============================================================
  // E120 — έλεγχος αναφορών πριν την εγγραφή
  // ============================================================

  /// Ψάχνει στον πλήρη τοπικό κατάλογο (περιλαμβάνει hidden/deleted).
  CategoryModel? findCategoryByUuid(String uuid) {
    for (final category in _categories) {
      if (category.uuid == uuid) return category;
    }
    return null;
  }

  /// Ψάχνει στον πλήρη τοπικό χάρτη υποκατηγοριών (περιλαμβάνει deleted).
  SubcategoryModel? findSubcategoryByUuid(
    String categoryUuid,
    String subcategoryUuid,
  ) {
    final subs = _subcategoriesByCategory[categoryUuid];
    if (subs == null) return null;
    for (final sub in subs) {
      if (sub.uuid == subcategoryUuid) return sub;
    }
    return null;
  }

  /// Έχει φορτώσει ο κατάλογος (κατηγορίες + υποκατηγορίες της κατηγορίας);
  bool hasLoadedCatalogFor(String categoryUuid) {
    return _categoriesLoaded && hasSubcategoriesLoadedFor(categoryUuid);
  }

  /// Έλεγχος ύπαρξης/ενεργότητας αναφορών κίνησης (E120).
  ///
  /// Αν ο κατάλογος δεν έχει φορτώσει, επιστρέφεται `catalogNotLoaded`
  /// ώστε η κίνηση να επιτραπεί και να επαληθευτεί στον συγχρονισμό.
  TransactionReferenceCheck checkReferences({
    String? categoryUuid,
    String? subcategoryUuid,
  }) {
    if (!_categoriesLoaded) {
      return const TransactionReferenceCheck(
        TransactionReferenceStatus.catalogNotLoaded,
      );
    }

    final catId = TransactionReferencePolicy.normalizeId(categoryUuid);
    final subId = TransactionReferencePolicy.normalizeId(subcategoryUuid);

    final category = catId == null ? null : findCategoryByUuid(catId);
    final subcategoriesLoaded =
        catId != null && hasSubcategoriesLoadedFor(catId);
    final subcategory = catId == null || subId == null
        ? null
        : findSubcategoryByUuid(catId, subId);

    return TransactionReferencePolicy.evaluate(
      catalogLoaded: true,
      categoryExists: category != null,
      categoryDeleted: category?.deleted ?? false,
      categoryHidden: category?.hidden ?? false,
      subcategoriesLoaded: subcategoriesLoaded,
      hasSubcategory: subId != null,
      subcategoryExists: subcategory != null,
      subcategoryDeleted: subcategory?.deleted ?? false,
      subcategoryHidden: subcategory?.hidden ?? false,
    );
  }

  // ============================================================
  // AUD-061 — πραγματική default υποκατηγορία
  // ============================================================

  /// Εξασφαλίζει ενεργή default υποκατηγορία για την [categoryUuid].
  ///
  /// Χρησιμοποιεί μόνο τον τοπικό χάρτη (καμία επιπλέον ανάγνωση):
  /// - ενεργή με το σωστό όνομα → επιστροφή,
  /// - διαγραμμένη → μόνο `deleted: false` + `updated_at`,
  /// - hidden ή κατειλημμένο σταθερό id → νέα default με auto id,
  /// - αλλιώς → δημιουργία στο σταθερό id χωρίς merge.
  Future<DefaultSubcategoryResult> ensureDefaultSubcategory({
    required String categoryUuid,
    required String transactionType,
  }) async {
    final uid = userId.trim();
    if (uid.isEmpty) {
      return const DefaultSubcategoryResult(
        outcome: DefaultSubcategoryOutcome.failed,
      );
    }

    if (!_subcategoriesByCategory.containsKey(categoryUuid)) {
      return const DefaultSubcategoryResult(
        outcome: DefaultSubcategoryOutcome.notLoaded,
      );
    }

    const name = SubcategoryPolicy.defaultSubcategoryName;
    final normalizedName = name.trim().toLowerCase();
    final fixedId = SubcategoryPolicy.defaultSubcategoryDocId;
    final raw =
        _subcategoriesByCategory[categoryUuid] ?? const <SubcategoryModel>[];

    bool matchesName(SubcategoryModel s) =>
        s.name.trim().toLowerCase() == normalizedName;

    final nameMatches = raw.where(matchesName).toList();

    SubcategoryModel? fixedDoc;
    for (final sub in raw) {
      if (sub.uuid == fixedId) {
        fixedDoc = sub;
        break;
      }
    }

    final hasActive = nameMatches.any((s) => !s.deleted && !s.hidden);
    final hasDeleted = nameMatches.any((s) => s.deleted && !s.hidden);
    final hasHidden = nameMatches.any((s) => s.hidden);
    final fixedIdOccupied = fixedDoc != null && !matchesName(fixedDoc);

    final plan = SubcategoryPolicy.planDefaultSubcategory(
      hasActive: hasActive,
      hasDeleted: hasDeleted,
      hasHidden: hasHidden,
      fixedIdOccupied: fixedIdOccupied,
    );

    final collection = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('categories')
        .doc(categoryUuid)
        .collection('subcategories');

    switch (plan) {
      case DefaultSubcategoryPlan.useActive:
        final model = nameMatches.firstWhere((s) => !s.deleted && !s.hidden);
        DebugConfig.print(
          'AUD-061 default subcategory: plan=$plan outcome=existing',
        );
        return DefaultSubcategoryResult(
          outcome: DefaultSubcategoryOutcome.existing,
          model: model,
        );

      case DefaultSubcategoryPlan.restoreDeleted:
        final target = nameMatches.firstWhere((s) => s.deleted && !s.hidden);
        final writeOutcome = await awaitWriteOutcome(
          collection.doc(target.uuid).update({
            'deleted': false,
            'updated_at': FieldValue.serverTimestamp(),
          }),
        );

        if (writeOutcome == WriteOutcome.confirmed ||
            writeOutcome == WriteOutcome.queued) {
          DebugConfig.print(
            'AUD-061 default subcategory: plan=$plan outcome=restored',
          );
          return DefaultSubcategoryResult(
            outcome: DefaultSubcategoryOutcome.restored,
            model: _copySubcategory(
              target,
              deleted: false,
              updatedAt: DateTime.now(),
            ),
          );
        }

        final recheck = _activeDefaultByName(categoryUuid, normalizedName);
        if (recheck != null) {
          return DefaultSubcategoryResult(
            outcome: DefaultSubcategoryOutcome.existing,
            model: recheck,
          );
        }

        DebugConfig.print(
          'AUD-061 default subcategory: plan=$plan outcome=$writeOutcome',
        );
        return DefaultSubcategoryResult(
          outcome: writeOutcome == WriteOutcome.denied
              ? DefaultSubcategoryOutcome.denied
              : DefaultSubcategoryOutcome.failed,
        );

      case DefaultSubcategoryPlan.createFixedId:
      case DefaultSubcategoryPlan.createAutoId:
        final ref = plan == DefaultSubcategoryPlan.createFixedId
            ? collection.doc(fixedId)
            : collection.doc();
        final writeOutcome = await awaitWriteOutcome(
          ref.set({
            'uuid': ref.id,
            'user_id': uid,
            'category_id': categoryUuid,
            'name': name,
            'icon_index': 0,
            'color': null,
            'is_system': false,
            'hidden': false,
            'display_order': 0,
            'created_at': FieldValue.serverTimestamp(),
            'updated_at': FieldValue.serverTimestamp(),
            'deleted': false,
          }),
        );

        if (writeOutcome == WriteOutcome.confirmed ||
            writeOutcome == WriteOutcome.queued) {
          DebugConfig.print(
            'AUD-061 default subcategory: plan=$plan outcome=created',
          );
          final now = DateTime.now();
          return DefaultSubcategoryResult(
            outcome: DefaultSubcategoryOutcome.created,
            model: SubcategoryModel(
              uuid: ref.id,
              userId: uid,
              categoryId: categoryUuid,
              name: name,
              iconIndex: 0,
              color: null,
              isSystem: false,
              hidden: false,
              displayOrder: 0,
              createdAt: now,
              updatedAt: now,
              deleted: false,
            ),
          );
        }

        final recheck = _activeDefaultByName(categoryUuid, normalizedName);
        if (recheck != null) {
          return DefaultSubcategoryResult(
            outcome: DefaultSubcategoryOutcome.existing,
            model: recheck,
          );
        }

        DebugConfig.print(
          'AUD-061 default subcategory: plan=$plan outcome=$writeOutcome',
        );
        return DefaultSubcategoryResult(
          outcome: writeOutcome == WriteOutcome.denied
              ? DefaultSubcategoryOutcome.denied
              : DefaultSubcategoryOutcome.failed,
        );
    }
  }

  SubcategoryModel? _activeDefaultByName(
    String categoryUuid,
    String normalizedName,
  ) {
    final raw = _subcategoriesByCategory[categoryUuid];
    if (raw == null) return null;
    for (final sub in raw) {
      if (!sub.deleted &&
          !sub.hidden &&
          sub.name.trim().toLowerCase() == normalizedName) {
        return sub;
      }
    }
    return null;
  }

  SubcategoryModel _copySubcategory(
    SubcategoryModel source, {
    required bool deleted,
    required DateTime updatedAt,
  }) {
    return SubcategoryModel(
      uuid: source.uuid,
      userId: source.userId,
      categoryId: source.categoryId,
      name: source.name,
      iconIndex: source.iconIndex,
      color: source.color,
      isSystem: source.isSystem,
      hidden: source.hidden,
      displayOrder: source.displayOrder,
      createdAt: source.createdAt,
      updatedAt: updatedAt,
      deleted: deleted,
    );
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    _disposed = true;

    _categoriesSubscription?.cancel();
    for (final sub in _subcategoriesSubscriptions.values) {
      sub.cancel();
    }
    _subcategoriesSubscriptions.clear();
    _subcategoriesByCategory.clear();

    super.dispose();
  }
}
