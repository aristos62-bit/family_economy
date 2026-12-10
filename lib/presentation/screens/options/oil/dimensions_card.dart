import 'package:material_ui/material_ui.dart';
import 'package:family_economy/core/theme/ui_tokens.dart';
import 'package:family_economy/core/utils/debug_config.dart';
import 'package:family_economy/core/accessibility/accessibility_service.dart';
import 'package:family_economy/core/utils/amount_parser.dart';
import 'package:family_economy/core/utils/currency_formatter.dart';
import 'package:family_economy/core/utils/number_display.dart';
import 'tank_type.dart';
import 'tank_calculations.dart';
import 'utils.dart' as oil_utils;

class DimensionsCard extends StatefulWidget {
  final TankType type;
  final double dim1;
  final double dim2;
  final double dim3;
  final void Function(TankType newType, double dim1, double dim2, double dim3) onChanged;

  const DimensionsCard({
    super.key,
    required this.type,
    required this.dim1,
    required this.dim2,
    required this.dim3,
    required this.onChanged,
  });

  @override
  State<DimensionsCard> createState() => DimensionsCardState();
}

class DimensionsCardState extends State<DimensionsCard> {
  late TextEditingController _dim1Ctrl;
  late TextEditingController _dim2Ctrl;
  late TextEditingController _dim3Ctrl;
  late TankType _selectedType;
  bool _isUpdating = false;

  /// AUD-038: σφάλματα από τη δέσμευση της αποθήκευσης (ανά πεδίο).
  final List<String?> _externalErrors = <String?>[null, null, null];

  /// AUD-038: τελευταία κατάσταση που συγχρονίστηκε στα controllers.
  TankType? _lastSyncedType;
  double? _lastSyncedDim1;
  double? _lastSyncedDim2;
  double? _lastSyncedDim3;

  @override
  void initState() {
    super.initState();
    _selectedType = widget.type;
    _dim1Ctrl = TextEditingController();
    _dim2Ctrl = TextEditingController();
    _dim3Ctrl = TextEditingController();
    _syncControllers();
  }

  @override
  void didUpdateWidget(covariant DimensionsCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    DebugConfig.print( 'OIL  📦 didUpdateWidget: oldType=${oldWidget.type}, newType=${widget.type}');
    if (oldWidget.type != widget.type) {
      DebugConfig.print( 'OIL  🔄 Type changed, clearing controllers');
      _selectedType = widget.type;
      _dim1Ctrl.clear();
      _dim2Ctrl.clear();
      _dim3Ctrl.clear();
      _clearExternalErrors();
      _lastSyncedType = null;
    }
    _syncControllers();
  }

  @override
  void dispose() {
    _dim1Ctrl.dispose();
    _dim2Ctrl.dispose();
    _dim3Ctrl.dispose();
    super.dispose();
  }

  void _syncControllers() {
    DebugConfig.print( 'OIL  🔍 _syncControllers: _isUpdating=$_isUpdating, widget.dim1=${widget.dim1}, dim2=${widget.dim2}, dim3=${widget.dim3}');
    // AUD-038: όσο ο τύπος και οι διαστάσεις μένουν ίδιες, το έγκυρο
    // μη δεσμευμένο κείμενο του χρήστη δεν αντικαθίσταται σε άσχετο rebuild.
    if (_lastSyncedType == widget.type &&
        _lastSyncedDim1 == widget.dim1 &&
        _lastSyncedDim2 == widget.dim2 &&
        _lastSyncedDim3 == widget.dim3) {
      return;
    }
    _lastSyncedType = widget.type;
    _lastSyncedDim1 = widget.dim1;
    _lastSyncedDim2 = widget.dim2;
    _lastSyncedDim3 = widget.dim3;

    _setControllerValue(_dim1Ctrl, widget.dim1);
    _setControllerValue(_dim2Ctrl, widget.dim2);
    if (_selectedType == TankType.rectangular) {
      _setControllerValue(_dim3Ctrl, widget.dim3);
    } else {
      if (_dim3Ctrl.text.isNotEmpty) {
        DebugConfig.print( 'OIL  🧹 Clearing dim3 controller (non-rectangular type)');
        _dim3Ctrl.clear();
      }
    }
  }

  /// AUD-034: μη έγκυρο κείμενο δεν αντικαθίσταται από το widget.
  void _setControllerValue(TextEditingController controller, double value) {
    final current =
        oil_utils.parseOilDimension(controller.text) ??
        (controller.text.trim().isEmpty ? 0.0 : value);
    if (current == value) return;
    DebugConfig.print( 'OIL  🔄 Updating controller from $current to $value');
    controller.text = value > 0
        ? CurrencyFormatter.formatForInput(value, trimTrailingZeros: true)
        : '';
  }

  void _clearExternalErrors() {
    for (var i = 0; i < _externalErrors.length; i++) {
      _externalErrors[i] = null;
    }
  }

  void _notifyChange() {
    if (_isUpdating) return;
    _commitVisibleValues(setErrors: false, markUpdating: true);
  }

  /// AUD-038: δεσμεύει όλες τις ορατές τιμές πριν από την αποθήκευση.
  ///
  /// Επιστρέφει `null` όταν όλα είναι έγκυρα/κενά (κενό = 0), αλλιώς το
  /// πρώτο [AmountInvalid]· σε αυτή την περίπτωση δεν καλεί καθόλου
  /// `onChanged` και γεμίζει inline σφάλματα στα μη έγκυρα πεδία.
  AmountParseResult? commitPendingValues() =>
      _commitVisibleValues(setErrors: true, markUpdating: false);

  AmountParseResult? _commitVisibleValues({
    required bool setErrors,
    required bool markUpdating,
  }) {
    final isRectangular = _selectedType == TankType.rectangular;
    final results = <AmountParseResult>[
      oil_utils.validateOilDimension(_dim1Ctrl.text),
      oil_utils.validateOilDimension(_dim2Ctrl.text),
      if (isRectangular) oil_utils.validateOilDimension(_dim3Ctrl.text),
    ];

    AmountParseResult? firstInvalid;
    final nextErrors = List<String?>.filled(3, null);
    for (var i = 0; i < results.length; i++) {
      final result = results[i];
      if (result is AmountInvalid) {
        firstInvalid ??= result;
        nextErrors[i] = oil_utils.oilDimensionError(result);
      }
    }

    if (firstInvalid != null) {
      if (setErrors) _applyExternalErrors(nextErrors);
      return firstInvalid;
    }

    // Έγκυρα/κενά πεδία καθαρίζουν το external σφάλμα τους.
    _applyExternalErrors(nextErrors);

    final newDim1 = results[0].valueOrNull ?? 0.0;
    final newDim2 = results[1].valueOrNull ?? 0.0;
    // AUD-038: το κρυφό dim3 δεν χρησιμοποιείται για μη ορθογώνιους τύπους.
    final newDim3 = isRectangular ? (results[2].valueOrNull ?? 0.0) : 0.0;

    DebugConfig.print(
      'OIL _commitVisibleValues: dims → $newDim1, $newDim2, $newDim3',
    );

    if (newDim1 == widget.dim1 &&
        newDim2 == widget.dim2 &&
        newDim3 == widget.dim3) {
      DebugConfig.print('OIL _commitVisibleValues: no change, returning');
      return null;
    }

    if (markUpdating) _isUpdating = true;
    DebugConfig.print(
      'OIL _commitVisibleValues: calling onChanged with ($newDim1, $newDim2, $newDim3)',
    );
    widget.onChanged(_selectedType, newDim1, newDim2, newDim3);

    if (markUpdating) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _isUpdating = false;
        DebugConfig.print('OIL _commitVisibleValues: _isUpdating reset to false');
      });
    }
    return null;
  }

  void _applyExternalErrors(List<String?> next) {
    var changed = false;
    for (var i = 0; i < _externalErrors.length; i++) {
      if (_externalErrors[i] != next[i]) {
        _externalErrors[i] = next[i];
        changed = true;
      }
    }
    if (changed && mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final brightness = context.brightness;
    final capacity = TankCalculator(
      type: _selectedType,
      dim1: oil_utils.parseOilDimension(_dim1Ctrl.text) ?? 0.0,
      dim2: oil_utils.parseOilDimension(_dim2Ctrl.text) ?? 0.0,
      dim3: oil_utils.parseOilDimension(_dim3Ctrl.text) ?? 0.0,
    ).capacity;

    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                'Διαστάσεις Δεξαμενής',
                style: TypographyUI.titleMedium(brightness),
              ),
            ),
            const SizedBox(height: 12),

            // Tank type selector
            SegmentedButton<TankType>(
              segments: [
                for (final type in TankType.values)
                  ButtonSegment(
                    value: type,
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(type.icon),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            type.displayName,
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
              selected: {_selectedType},
              onSelectionChanged: (Set<TankType> set) {
                final newType = set.first;
                setState(() {
                  _selectedType = newType;
                  _dim1Ctrl.clear();
                  _dim2Ctrl.clear();
                  _dim3Ctrl.clear();
                  _clearExternalErrors();
                  _lastSyncedType = null;
                });
                // Καλούμε απευθείας, όχι μέσω _notifyChange που μπορεί να μπλοκαριστεί από _isUpdating
                widget.onChanged(newType, 0, 0, 0);
                AccessibilityService.announcePolite(
                  'Επιλέξατε ${newType.displayName} δεξαμενή',
                );
              },
            ),
            const SizedBox(height: 16),

            ..._buildDimensionFields(),
            const SizedBox(height: 12),

            Text(
              capacity > 0
                  ? 'Συνολική χωρητικότητα: '
                        '${NumberDisplay.quantity(capacity, decimals: 1, unit: 'λίτρα')}'
                  : 'Συμπληρώστε διαστάσεις για υπολογισμό χωρητικότητας',
              style: TypographyUI.bodyMedium(brightness),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildDimensionFields() {
    final labels = _selectedType.dimensionLabels;
    final controllers = [
      _dim1Ctrl,
      _dim2Ctrl,
      if (_selectedType == TankType.rectangular) _dim3Ctrl,
    ];
    final icons = [
      Icons.straighten_rounded,
      Icons.straighten_rounded,
      Icons.height_rounded,
    ];

    List<Widget> fields = [];
    for (int i = 0; i < controllers.length; i++) {
      final index = i;
      fields.add(
        KeyedSubtree(
          // AUD-038: νέο state ανά τύπο → καθαρίζει και τα inline σφάλματα
          // του πεδίου όταν αλλάζει ο τύπος δεξαμενής.
          key: ValueKey<String>(
            'oil-dim-${tankTypeToStorage(_selectedType)}-$index',
          ),
          child: oil_utils.buildNumberField(
            label: labels[i],
            controller: controllers[i],
            icon: icons[i],
            externalErrorText: _externalErrors[index],
            onResult: (_) {
              if (_externalErrors[index] == null) return;
              setState(() => _externalErrors[index] = null);
            },
            onEditingComplete: () => _notifyChange(),
          ),
        ),
      );
      if (i < controllers.length - 1) fields.add(const SizedBox(height: 8));
    }
    return fields;
  }
}