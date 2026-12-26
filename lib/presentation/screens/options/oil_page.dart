import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:family_economy/core/utils/debug_config.dart';
import 'package:family_economy/core/accessibility/accessibility_service.dart';
import 'package:family_economy/core/messaging/app_messenger.dart';
import 'package:family_economy/core/theme/ui_tokens.dart';
import 'package:family_economy/core/utils/message_policy.dart';
import 'package:family_economy/core/utils/write_outcome.dart';
import 'package:family_economy/core/session/session_scope.dart';
import 'package:family_economy/core/services/connectivity_service.dart';
import 'oil/oil.dart';

class OilPage extends StatefulWidget {
  const OilPage({super.key});

  @override
  State<OilPage> createState() => _OilPageState();
}

class _OilPageState extends State<OilPage> {
  // Data
  TankSettings? _settings;
  TankCalculator? _calculator;
  bool _isLoading = true;
  bool _isSaving = false;
  bool _settingsLoaded = false;
  String? _errorMessage;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _tankSub;
  bool _hasOilTankDoc = false;

  /// AUD-038: πρόσβαση στη δέσμευση των ορατών διαστάσεων πριν τη γραφή.
  final GlobalKey<DimensionsCardState> _dimensionsKey =
      GlobalKey<DimensionsCardState>();

  @override
  void dispose() {
    _tankSub?.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    AccessibilityService.announceAfterFirstFrame(
      context,
      'Σελίδα Δεξαμενής Πετρελαίου. Ρυθμίσεις, καταχώρηση αγορών και υπολογισμοί κατανάλωσης.',
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_settingsLoaded) {
      _settingsLoaded = true;
      _loadSettings();
    }
  }

  Future<void> _loadSettings() async {
    final userId = context.session.userId;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('settings')
          .doc('oil_tank')
          .get();

      if (!mounted) return;

      if (doc.exists) {
        final data = doc.data() ?? {};

        // DEBUG: Εκτύπωση raw τιμών από Firestore
        DebugConfig.print(
          '🔍 OIL Raw Firestore: length_cm=${data['length_cm']}, width_cm=${data['width_cm']}, height_cm=${data['height_cm']}',
        );

        final settings = TankSettings.fromFirestore(data);
        setState(() {
          _settings = settings;
          _calculator = TankCalculator(
            type: settings.type,
            dim1: settings.dim1,
            dim2: settings.dim2,
            dim3: settings.dim3,
          );
          _isLoading = false;
          _hasOilTankDoc = true;
        });
        // Προσθήκη debug: εκτύπωση των διαστάσεων μετά το setState
        DebugConfig.print(
          '📐 OIL after load: type=${settings.type}, dim1=${settings.dim1}, dim2=${settings.dim2}, dim3=${settings.dim3}',
        );
        DebugConfig.print(
          '🗺️ OIL dimensionsByType: ${settings.dimensionsByType}',
        );
      } else {
        // New user, create default rectangular tank
        final defaultDimensions = <String, List<double>>{
          tankTypeToStorage(TankType.rectangular): [0.0, 0.0, 0.0],
        };
        final defaultSettings = TankSettings(
          type: TankType.rectangular,
          dim1: 0,
          dim2: 0,
          dim3: 0,
          currentHeight: 0,
          lastOrderLiters: 0,
          pricePerLiter: 0,
          showFutureAsHeight: true,
          avgCostPerLiter: 0,
          litersAtLastPurchase: 0,
          dimensionsByType: defaultDimensions,
        );
        setState(() {
          _settings = defaultSettings;
          _calculator = TankCalculator(
            type: defaultSettings.type,
            dim1: defaultSettings.dim1,
            dim2: defaultSettings.dim2,
            dim3: defaultSettings.dim3,
          );
          _isLoading = false;
          _hasOilTankDoc = false;
        });
      }

      DebugConfig.print(
        '🛢 OIL Loaded settings: type=${_settings!.type}, dims=${_settings!.dim1},${_settings!.dim2},${_settings!.dim3}',
      );
    } catch (e) {
      DebugConfig.print('❌ oil load error: $e');
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage =
            'Αποτυχία φόρτωσης ρυθμίσεων δεξαμενής. Δοκιμάστε ξανά.';
      });
      return;
    }

    if (!mounted) return;
    await _startTankListener(userId);
  }

  /// E169: ο listener ξεκινά μόνο μετά την επιτυχή αρχική φόρτωση και
  /// ενημερώνει μόνο τα 3 υπολογισμένα πεδία + `_hasOilTankDoc`.
  Future<void> _startTankListener(String userId) async {
    await _tankSub?.cancel();
    _tankSub = null;
    if (!mounted) return;
    _tankSub = FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('settings')
        .doc('oil_tank')
        .snapshots()
        .listen(
          _onTankSnapshot,
          onError: (Object _) {
            DebugConfig.print('oil_tank listener error');
          },
        );
  }

  void _onTankSnapshot(DocumentSnapshot<Map<String, dynamic>> snapshot) {
    if (!mounted) return;
    if (!snapshot.exists) {
      if (_hasOilTankDoc) {
        setState(() => _hasOilTankDoc = false);
      }
      return;
    }

    final data = snapshot.data() ?? const <String, dynamic>{};
    final avgCost = (data['avg_cost_per_liter'] as num?)?.toDouble() ?? 0;
    final litersAtLast =
        (data['liters_at_last_purchase'] as num?)?.toDouble() ?? 0;
    final rawDate = data['last_purchase_date'];
    DateTime? parsedDate;
    if (rawDate is String) {
      parsedDate = DateTime.tryParse(rawDate);
    } else if (rawDate is Timestamp) {
      parsedDate = rawDate.toDate();
    }
    final lastPurchaseDate = parsedDate?.toLocal();

    setState(() {
      _hasOilTankDoc = true;
      _settings = _settings?.withComputedFields(
        avgCostPerLiter: avgCost,
        litersAtLastPurchase: litersAtLast,
        lastPurchaseDate: lastPurchaseDate,
      );
    });
  }

  Future<void> _saveSettings() async {
    if (_isSaving) return;

    final connectivity = context.read<ConnectivityService>();
    if (connectivity.isOffline) {
      AppMessenger.warning(
        context,
        MessagePolicy.offlineBlocked('αποθήκευση'),
      );
      return;
    }

    if (_settings == null) return;

    // AUD-038: το blur του πεδίου τρέχει το commit του CustomCurrencyField.
    FocusScope.of(context).unfocus();

    final dimensionsState = _dimensionsKey.currentState;
    if (dimensionsState == null) {
      // Fail closed: χωρίς δέσμευση των ορατών τιμών δεν γίνεται γραφή.
      DebugConfig.print('OIL save blocked: dimensions state not available');
      AppMessenger.error(context, MessagePolicy.genericError);
      return;
    }

    final invalid = dimensionsState.commitPendingValues();
    if (invalid != null) {
      DebugConfig.print('OIL save blocked: invalid dimension');
      AppMessenger.error(
        context,
        oilDimensionError(invalid) ?? MessagePolicy.genericError,
      );
      final cardContext = _dimensionsKey.currentContext;
      if (cardContext != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          Scrollable.ensureVisible(
            cardContext,
            duration: const Duration(milliseconds: 250),
            alignment: 0.1,
          );
        });
      }
      return;
    }

    // Ενημέρωση του dimensionsByType map με τις τρέχουσες διαστάσεις
    final updatedMap = Map<String, List<double>>.from(
      _settings!.dimensionsByType,
    );
    updatedMap[tankTypeToStorage(_settings!.type)] = [
      _settings!.dim1,
      _settings!.dim2,
      _settings!.dim3,
    ];
    final settingsToSave = _settings!.copyWith(dimensionsByType: updatedMap);

    final userId = context.session.userId;
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      await settingsToSave.save(userId, includeComputedFields: false);
      if (!mounted) return;
      setState(() => _isSaving = false);
      AppMessenger.success(context, 'Οι ρυθμίσεις της δεξαμενής αποθηκεύτηκαν');
    } catch (e) {
      DebugConfig.print('❌ oil save error: $e');
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorMessage =
            'Αποτυχία αποθήκευσης ρυθμίσεων δεξαμενής. Δοκιμάστε ξανά.';
      });
      AccessibilityService.announceError(_errorMessage!);
    }
  }

  /// Διαβάζει το ιστορικό αγορών από τη cache· `null` σε σφάλμα/αδυναμία
  /// ανάγνωσης (κανένα write).
  Future<List<OilPurchase>?> _readPurchasesCache(String userId) async {
    QuerySnapshot<Map<String, dynamic>> snapshot;
    try {
      snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('oil_purchases')
          .get(const GetOptions(source: Source.cache));
    } catch (_) {
      return null;
    }
    try {
      return snapshot.docs.map(purchaseFromDoc).toList();
    } catch (_) {
      return null;
    }
  }

  /// E169/E173: γράφει τα 3 υπολογισμένα πεδία στο `oil_tank` μέσα στο batch
  /// (merge αν υπάρχει doc, αλλιώς πλήρες createMap).
  void _setTankFieldsInBatch(
    WriteBatch batch,
    DocumentReference<Map<String, dynamic>> tankRef,
    TankSettings currentSettings,
    OilTankFields fields,
  ) {
    if (_hasOilTankDoc) {
      batch.set(tankRef, {
        'avg_cost_per_liter': fields.avgCostPerLiter,
        'liters_at_last_purchase': fields.litersAtLastPurchase,
        'last_purchase_date':
            fields.lastPurchaseDate?.toUtc().toIso8601String(),
        'updated_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } else {
      final createMap = currentSettings
          .withComputedFields(
            avgCostPerLiter: fields.avgCostPerLiter,
            litersAtLastPurchase: fields.litersAtLastPurchase,
            lastPurchaseDate: fields.lastPurchaseDate,
          )
          .toMap();
      batch.set(tankRef, createMap, SetOptions(merge: true));
    }
  }

  /// E169/E177: edit αγοράς με cache read + atomic batch (αγορά + oil_tank).
  /// Επιστρέφει `null` όταν δεν στάλθηκε τίποτα (cache/προετοιμασία).
  Future<WriteOutcome?> _savePurchaseEdit(
    String userId, {
    required String docId,
    required DateTime newDate,
    required double newPrice,
    required double newLiters,
    required void Function(Object error) onLateError,
  }) async {
    final currentSettings = _settings;
    if (currentSettings == null) return null;

    final before = await _readPurchasesCache(userId);
    if (before == null) return null;

    if (!before.any((purchase) => purchase.id == docId)) return null;

    final delta = editLitersDelta(before, docId, newDate, newLiters);
    if (delta == null) return null;

    final after = before
        .map(
          (purchase) => purchase.id == docId
              ? OilPurchase(
                  id: purchase.id,
                  purchaseDate: newDate,
                  liters: newLiters,
                  pricePerLiter: newPrice,
                )
              : purchase,
        )
        .toList();
    final fields = computeTankFields(
      purchases: after,
      currentLiters: currentSettings.litersAtLastPurchase,
      litersDelta: delta,
      capacity: _calculator?.capacity ?? 0,
    );

    final userRef = FirebaseFirestore.instance
        .collection('users')
        .doc(userId);
    final batch = FirebaseFirestore.instance.batch();
    batch.update(userRef.collection('oil_purchases').doc(docId), {
      'purchase_date': newDate.toUtc().toIso8601String(),
      'price_per_liter': newPrice,
      'liters': newLiters,
    });
    _setTankFieldsInBatch(
      batch,
      userRef.collection('settings').doc('oil_tank'),
      currentSettings,
      fields,
    );

    return awaitWriteOutcome(
      batch.commit(),
      timeout: const Duration(seconds: 3),
      onLateError: onLateError,
    );
  }

  /// E173: delete αγοράς με cache read + atomic batch (delete + oil_tank).
  /// Επιστρέφει `null` όταν δεν στάλθηκε τίποτα (cache/προετοιμασία).
  Future<WriteOutcome?> _savePurchaseDelete(
    String userId, {
    required String docId,
    required void Function(Object error) onLateError,
  }) async {
    final currentSettings = _settings;
    if (currentSettings == null) return null;

    final before = await _readPurchasesCache(userId);
    if (before == null) return null;

    if (!before.any((purchase) => purchase.id == docId)) return null;

    final delta = deleteLitersDelta(before, docId);
    if (delta == null) return null;

    final after = before.where((purchase) => purchase.id != docId).toList();
    final fields = computeTankFields(
      purchases: after,
      currentLiters: currentSettings.litersAtLastPurchase,
      litersDelta: delta,
      capacity: _calculator?.capacity ?? 0,
    );

    final userRef = FirebaseFirestore.instance
        .collection('users')
        .doc(userId);
    final batch = FirebaseFirestore.instance.batch();
    batch.delete(userRef.collection('oil_purchases').doc(docId));
    _setTankFieldsInBatch(
      batch,
      userRef.collection('settings').doc('oil_tank'),
      currentSettings,
      fields,
    );

    return awaitWriteOutcome(
      batch.commit(),
      timeout: const Duration(seconds: 3),
      onLateError: onLateError,
    );
  }

  void _onTankChanged(TankType newType, double dim1, double dim2, double dim3) {
    if (_settings == null) return;

    DebugConfig.print(
      '🔄 _onTankChanged called: oldType=${_settings!.type}, newType=$newType, incoming dims=$dim1,$dim2,$dim3',
    );

    if (newType != _settings!.type) {
      // Αποθήκευσε τον παλιό τύπο στο map
      final newDimensionsByType = Map<String, List<double>>.from(
        _settings!.dimensionsByType,
      );
      newDimensionsByType[tankTypeToStorage(_settings!.type)] = [
        _settings!.dim1,
        _settings!.dim2,
        _settings!.dim3,
      ];
      DebugConfig.print(
        '💾 Saving dims for ${tankTypeToStorage(_settings!.type)}: ${_settings!.dim1}, ${_settings!.dim2}, ${_settings!.dim3}',
      );
      DebugConfig.print(
        '🗺️ Full dimensionsByType before switch: $newDimensionsByType',
      );

      // Ανάκτησε αποθηκευμένες διαστάσεις για τον νέο τύπο
      final savedDims = newDimensionsByType[tankTypeToStorage(newType)];
      DebugConfig.print(
        '🔍 Looking up dims for ${tankTypeToStorage(newType)}: $savedDims',
      );
      if (savedDims != null) {
        dim1 = savedDims[0];
        dim2 = savedDims[1];
        dim3 = savedDims[2];
        DebugConfig.print(
          '📌 Using saved dimensions for $newType: $dim1,$dim2,$dim3',
        );
      } else {
        // 🔥 ΑΛΛΑΓΗ: ΔΕΝ μηδενίζουμε, κρατάμε ό,τι μας δόθηκε από τα πεδία
        DebugConfig.print(
          '📌 No saved dimensions for $newType, keeping incoming values: $dim1,$dim2,$dim3',
        );
        // Δεν αλλάζουμε τα dim1, dim2, dim3 – παραμένουν όπως ήρθαν
      }

      setState(() {
        _settings = _settings!.copyWith(
          type: newType,
          dim1: dim1,
          dim2: dim2,
          dim3: dim3,
          dimensionsByType: newDimensionsByType,
        );
        _calculator = TankCalculator(
          type: newType,
          dim1: dim1,
          dim2: dim2,
          dim3: dim3,
        );
        DebugConfig.print(
          '✅ _settings updated after type change: type=${_settings!.type}, dims=${_settings!.dim1},${_settings!.dim2},${_settings!.dim3}',
        );
      });
    } else {
      // Ίδιος τύπος – ενημέρωσε το map με τις νέες διαστάσεις
      final newDimensionsByType = Map<String, List<double>>.from(
        _settings!.dimensionsByType,
      );
      newDimensionsByType[tankTypeToStorage(newType)] = [dim1, dim2, dim3];

      setState(() {
        _settings = _settings!.copyWith(
          dim1: dim1,
          dim2: dim2,
          dim3: dim3,
          dimensionsByType: newDimensionsByType,
        );
        _calculator = TankCalculator(
          type: newType,
          dim1: dim1,
          dim2: dim2,
          dim3: dim3,
        );
        DebugConfig.print(
          '✅ _settings updated (same type): dims=$dim1,$dim2,$dim3',
        );
      });
    }
  }

  void _onHeightChanged(double newHeight) {
    if (_settings == null) return;
    setState(() {
      _settings = _settings!.copyWith(currentHeight: newHeight);
    });
  }

  /// E174: εφαρμόζει μόνο τη νέα στάθμη· τα 3 υπολογισμένα πεδία τα φέρνει
  /// ο listener του `oil_tank`.
  void _onPurchaseSaved(double newHeight) {
    if (!mounted || _settings == null) return;
    setState(() {
      _settings = _settings!.copyWith(currentHeight: newHeight);
    });
  }

  /// E174: επαναφορά στάθμης μετά από late error, μόνο αν δεν έχει αλλάξει
  /// στο μεταξύ.
  void _onPurchaseReverted(double previousHeight, double appliedHeight) {
    if (!mounted || _settings == null) return;
    if (_settings!.currentHeight != appliedHeight) return;
    setState(() {
      _settings = _settings!.copyWith(currentHeight: previousHeight);
    });
  }

  Future<PurchaseSaveResult?> _savePurchaseAdd({
    required String userId,
    required DateTime purchaseDate,
    required double pricePerLiter,
    required double liters,
    required double existingPrice,
    required void Function(Object error) onLateError,
  }) async {
    final settings = _settings;
    final calculator = _calculator;
    if (settings == null || calculator == null) return null;
    return savePurchaseAdd(
      userId: userId,
      settings: settings,
      calculator: calculator,
      hasOilTankDoc: _hasOilTankDoc,
      purchaseDate: purchaseDate,
      pricePerLiter: pricePerLiter,
      liters: liters,
      existingPrice: existingPrice,
      onLateError: onLateError,
    );
  }

  double get currentLiters =>
      _calculator?.volumeFromHeight(_settings?.currentHeight ?? 0) ?? 0;

  double get consumedLiters {
    final litersAtLast = _settings?.litersAtLastPurchase ?? 0;
    if (litersAtLast <= 0) return 0;
    return (litersAtLast - currentLiters).clamp(0.0, litersAtLast);
  }

  double get consumedCost => consumedLiters * (_settings?.avgCostPerLiter ?? 0);

  int get activeHeatingDays {
    final lastPurchase = _settings?.lastPurchaseDate;
    if (lastPurchase == null) return 1;
    final endDate = _settings?.lastUsageEndDate ?? DateTime.now();
    if (endDate.isBefore(lastPurchase)) return 1;
    final days = endDate.difference(lastPurchase).inDays;
    return days.clamp(1, 99999);
  }

  double get dailyConsumption =>
      activeHeatingDays > 0 ? consumedLiters / activeHeatingDays : 0;
  double get dailyCost => dailyConsumption * (_settings?.avgCostPerLiter ?? 0);

  // Responsive helpers
  double _getMaxWidth(double screenWidth) {
    if (screenWidth > 1200) return 800;
    if (screenWidth > 600) return 700;
    return screenWidth;
  }

  double _getHorizontalPadding(double screenWidth) {
    if (screenWidth > 1200) return 32.0;
    if (screenWidth > 600) return 24.0;
    return 16.0;
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return _buildLoadingState();
    if (_errorMessage != null) return _buildErrorState();
    if (_settings == null || _calculator == null) {
      return const SizedBox.shrink();
    }

    final currentLiters = this.currentLiters;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Δεξαμενή Πετρελαίου'),
        actions: [
          IconButton(
            onPressed: () => showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: ColorsUI.getSurface(context.brightness),
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              builder: (_) => PurchaseHistorySheet(
                userId: context.session.userId,
                onSaveEdit: _savePurchaseEdit,
                onDeletePurchase: _savePurchaseDelete,
              ),
            ),
            icon: const ExcludeSemantics(child: Icon(Icons.history_rounded)),
            tooltip: 'Ιστορικό αγορών',
          ),
          IconButton(
            onPressed: _isSaving ? null : _saveSettings,
            icon: _isSaving
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: ExcludeSemantics(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : const ExcludeSemantics(child: Icon(Icons.save_rounded)),
            tooltip: 'Αποθήκευση ρυθμίσεων',
          ),
        ],
      ),
      body: _isLoading
          ? _buildLoadingState()
          : _errorMessage != null
          ? _buildErrorState()
          : SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final maxWidth = _getMaxWidth(constraints.maxWidth);
                  final padding = _getHorizontalPadding(constraints.maxWidth);
                  final fillFraction = _calculator!.capacity > 0
                      ? (_settings!.currentHeight /
                                _calculator!.heightFromVolume(
                                  _calculator!.capacity,
                                ))
                            .clamp(0.0, 1.0)
                      : 0.0;

                  return Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: maxWidth),
                      child: SingleChildScrollView(
                        padding: EdgeInsets.all(padding),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TankVisual(
                              type: _settings!.type,
                              fillFraction: fillFraction,
                              dim1: _settings!.dim1,
                              dim2: _settings!.dim2,
                              dim3: _settings!.dim3,
                            ),
                            const SizedBox(height: 16),
                            DimensionsCard(
                              key: _dimensionsKey,
                              type: _settings!.type,
                              dim1: _settings!.dim1,
                              dim2: _settings!.dim2,
                              dim3: _settings!.dim3,
                              onChanged: _onTankChanged,
                            ),
                            const SizedBox(height: 12),
                            CurrentLevelCard(
                              type: _settings!.type,
                              dim1: _settings!.dim1,
                              dim2: _settings!.dim2,
                              dim3: _settings!.dim3,
                              currentHeight: _settings!.currentHeight,
                              currentLiters: currentLiters,
                              onHeightChanged: _onHeightChanged,
                            ),
                            const SizedBox(height: 12),
                            PurchaseCard(
                              settings: _settings!,
                              calculator: _calculator!,
                              onPurchaseSaved: _onPurchaseSaved,
                              onPurchaseReverted: _onPurchaseReverted,
                              onSavePurchase: _savePurchaseAdd,
                            ),
                            const SizedBox(height: 12),
                            ConsumptionCard(
                              settings: _settings!,
                              calculator: _calculator!,
                              currentLiters: currentLiters,
                              consumedLiters: consumedLiters,
                              consumedCost: consumedCost,
                              activeHeatingDays: activeHeatingDays,
                              dailyConsumption: dailyConsumption,
                              dailyCost: dailyCost,
                            ),
                            const SizedBox(height: 12),
                            FutureLevelCard(
                              settings: _settings!,
                              calculator: _calculator!,
                              currentLiters: currentLiters,
                              currentHeight: _settings!.currentHeight,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }

  Widget _buildLoadingState() {
    return Semantics(
      liveRegion: true,
      label: 'Φόρτωση ρυθμίσεων δεξαμενής. Παρακαλώ περιμένετε.',
      excludeSemantics: true,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(40.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ExcludeSemantics(
                child: CircularProgressIndicator(color: context.cPrimary),
              ),
              const SizedBox(height: 16),
              ExcludeSemantics(
                child: Text(
                  'Φόρτωση ρυθμίσεων δεξαμενής...',
                  style: context.bodyMd,
                ),
              ),
            ],
          ),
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
                Icons.error_outline,
                size: 48,
                color: ColorsUI.getError(context.brightness),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _errorMessage ?? 'Άγνωστο σφάλμα',
              style: context.bodyMd,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                OutlinedButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  child: const Text('Κλείσιμο'),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: _loadSettings,
                  child: const Text('Προσπάθεια ξανά'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
