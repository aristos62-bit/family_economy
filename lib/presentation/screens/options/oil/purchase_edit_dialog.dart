// ============================================================
// FILE: purchase_edit_dialog.dart
// Path: lib/presentation/screens/options/oil/purchase_edit_dialog.dart
// Ρόλος: Διάλογος edit αγοράς πετρελαίου (E169/E177).
// - Επιστρέφει WriteOutcome μέσω pop· τα μηνύματα έκβασης τα δείχνει το sheet
//   με AppMessenger.showWriteOutcome.
// - null/εξαίρεση callback: μένει ανοιχτός με inline saveError.
// - Offline guard/validation inline· κατά saving κλείδωμα πεδίων/«Άκυρο».
// ============================================================

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'package:family_economy/core/accessibility/accessibility_service.dart';
import 'package:family_economy/core/services/connectivity_service.dart';
import 'package:family_economy/core/theme/ui_tokens.dart';
import 'package:family_economy/core/utils/amount_parser.dart';
import 'package:family_economy/core/utils/currency_formatter.dart';
import 'package:family_economy/core/utils/message_policy.dart';
import 'package:family_economy/core/utils/write_outcome.dart';
import 'utils.dart' as oil_utils;

typedef PurchaseEditSaveCallback =
    Future<WriteOutcome?> Function({
      required String docId,
      required DateTime newDate,
      required double newPrice,
      required double newLiters,
    });

class PurchaseEditDialog extends StatefulWidget {
  final String docId;
  final DateTime initialDate;
  final double initialPrice;
  final double initialLiters;
  final PurchaseEditSaveCallback onSaveEdit;

  const PurchaseEditDialog({
    super.key,
    required this.docId,
    required this.initialDate,
    required this.initialPrice,
    required this.initialLiters,
    required this.onSaveEdit,
  });

  @override
  State<PurchaseEditDialog> createState() => _PurchaseEditDialogState();
}

class _PurchaseEditDialogState extends State<PurchaseEditDialog> {
  late final TextEditingController _priceCtrl;
  late final TextEditingController _litersCtrl;
  late DateTime _editDate;

  bool _isSaving = false;
  String? _priceError;
  String? _litersError;
  String? _saveError;
  final GlobalKey _saveErrorKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _priceCtrl = TextEditingController(
      text: CurrencyFormatter.formatForInput(
        widget.initialPrice,
        decimalDigits: 4,
        trimTrailingZeros: true,
      ),
    );
    _litersCtrl = TextEditingController(
      text: CurrencyFormatter.formatForInput(
        widget.initialLiters,
        decimalDigits: 3,
        trimTrailingZeros: true,
      ),
    );
    _editDate = widget.initialDate;
  }

  @override
  void dispose() {
    _priceCtrl.dispose();
    _litersCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickEditDate() async {
    if (_isSaving) return;
    final now = DateTime.now();
    final firstDate = DateTime(2000);
    final local = _editDate.toLocal();
    var initial = local.isAfter(now) ? now : local;
    if (initial.isBefore(firstDate)) initial = firstDate;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: firstDate,
      lastDate: now,
      helpText: 'Ημερομηνία αγοράς',
      cancelText: 'Άκυρο',
      confirmText: 'Επιλογή',
    );
    if (!mounted || picked == null) return;
    setState(() => _editDate = picked);
  }

  void _scrollToSaveError() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final errorContext = _saveErrorKey.currentContext;
      if (!mounted || errorContext == null) return;
      Scrollable.ensureVisible(
        errorContext,
        duration: const Duration(milliseconds: 250),
        alignment: 0.5,
      );
    });
  }

  void _showInlineSaveError(String message) {
    setState(() {
      _isSaving = false;
      _saveError = message;
    });
    AccessibilityService.announceError(message);
    _scrollToSaveError();
  }

  Future<void> _handleSave() async {
    if (_isSaving) return;

    final newPrice = oil_utils.parseOilPrice(_priceCtrl.text);
    final newLiters = oil_utils.parseOilLiters(_litersCtrl.text);
    if (newPrice == null || newLiters == null) {
      const priceMessage = 'Συμπληρώστε έγκυρη τιμή.';
      const litersMessage = 'Συμπληρώστε έγκυρα λίτρα.';
      setState(() {
        _priceError = newPrice == null ? priceMessage : null;
        _litersError = newLiters == null ? litersMessage : null;
        _saveError = null;
      });
      AccessibilityService.announceError(
        newPrice == null && newLiters == null
            ? 'Συμπληρώστε έγκυρη τιμή και λίτρα.'
            : (newPrice == null ? priceMessage : litersMessage),
      );
      return;
    }

    if (!mounted) return;
    if (context.read<ConnectivityService>().isOffline) {
      final message = MessagePolicy.offlineBlocked('αποθήκευση');
      _showInlineSaveError(message);
      return;
    }

    setState(() {
      _isSaving = true;
      _priceError = null;
      _litersError = null;
      _saveError = null;
    });

    try {
      final outcome = await widget.onSaveEdit(
        docId: widget.docId,
        newDate: _editDate,
        newPrice: newPrice,
        newLiters: newLiters,
      );
      if (!mounted) return;
      if (outcome == null) {
        _showInlineSaveError(
          MessagePolicy.actionError('αποθήκευσης αγοράς'),
        );
        return;
      }
      if (ModalRoute.of(context)?.isCurrent ?? false) {
        Navigator.pop(context, outcome);
      } else if (mounted) {
        setState(() => _isSaving = false);
      }
    } catch (_) {
      if (!mounted) return;
      _showInlineSaveError(
        MessagePolicy.actionError('αποθήκευσης αγοράς'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final brightness = context.brightness;
    final fmt = DateFormat('dd/MM/yyyy');
    final priceError = _priceError;
    final litersError = _litersError;
    return PopScope(
      canPop: !_isSaving,
      child: AlertDialog(
        title: Row(
          children: [
            ExcludeSemantics(
              child: Icon(
                Icons.edit_rounded,
                color: ColorsUI.getPrimary(brightness),
                size: 22,
              ),
            ),
            const SizedBox(width: 8),
            const Expanded(child: Text('Επεξεργασία Αγοράς')),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AccessibilityService.semanticButton(
                label: 'Ημερομηνία: ${fmt.format(_editDate.toLocal())}',
                onPressed: _isSaving ? null : _pickEditDate,
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: _isSaving ? null : _pickEditDate,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: ColorsUI.getBorder(brightness),
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        ExcludeSemantics(
                          child: Icon(
                            Icons.calendar_today_rounded,
                            size: 16,
                            color: ColorsUI.getPrimary(brightness),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          fmt.format(_editDate.toLocal()),
                          style: TypographyUI.bodyMedium(brightness),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              oil_utils.buildNumberField(
                label: 'Τιμή (€/λίτρο)',
                controller: _priceCtrl,
                icon: Icons.euro_rounded,
                policy: AmountFieldPolicy.pricePerLiter,
                externalErrorText: priceError,
                enabled: !_isSaving,
                onResult: (_) {
                  if (_priceError != null) {
                    setState(() => _priceError = null);
                  }
                },
                onEditingComplete: () {},
              ),
              const SizedBox(height: 12),
              oil_utils.buildNumberField(
                label: 'Λίτρα',
                controller: _litersCtrl,
                icon: Icons.local_gas_station_rounded,
                policy: AmountFieldPolicy.liters,
                externalErrorText: litersError,
                enabled: !_isSaving,
                onResult: (_) {
                  if (_litersError != null) {
                    setState(() => _litersError = null);
                  }
                },
                onEditingComplete: () {},
              ),
              if (_saveError != null) ...[
                const SizedBox(height: 8),
                Text(
                  _saveError!,
                  key: _saveErrorKey,
                  style: TypographyUI.bodySmall(
                    brightness,
                  ).copyWith(color: ColorsUI.getError(brightness)),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _isSaving
                ? null
                : () {
                    if (ModalRoute.of(context)?.isCurrent ?? false) {
                      Navigator.pop(context);
                    }
                  },
            child: const Text('Άκυρο'),
          ),
          ElevatedButton(
            onPressed: _isSaving ? null : _handleSave,
            child: _isSaving
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 18,
                        height: 18,
                        child: ExcludeSemantics(
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: ColorsUI.getOnPrimary(brightness),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text('Αποθήκευση...'),
                    ],
                  )
                : const Text('Αποθήκευση'),
          ),
        ],
      ),
    );
  }
}
