// ============================================================
// FILE: purchase_delete_dialog.dart
// Path: lib/presentation/screens/options/oil/purchase_delete_dialog.dart
// Ρόλος: Διάλογος διαγραφής αγοράς πετρελαίου (E173).
// - Επιστρέφει WriteOutcome μέσω pop· τα μηνύματα έκβασης τα δείχνει το sheet
//   με AppMessenger.showWriteOutcome.
// - null/εξαίρεση callback: μένει ανοιχτός με inline deleteError.
// - Offline guard inline· κατά deleting κλείδωμα κουμπιών + PopScope.
// ============================================================

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'package:family_economy/core/accessibility/accessibility_service.dart';
import 'package:family_economy/core/services/connectivity_service.dart';
import 'package:family_economy/core/theme/ui_tokens.dart';
import 'package:family_economy/core/utils/message_policy.dart';
import 'package:family_economy/core/utils/write_outcome.dart';

typedef PurchaseDeleteCallback =
    Future<WriteOutcome?> Function({required String docId});

class PurchaseDeleteDialog extends StatefulWidget {
  final String docId;
  final DateTime date;
  final PurchaseDeleteCallback onDelete;

  const PurchaseDeleteDialog({
    super.key,
    required this.docId,
    required this.date,
    required this.onDelete,
  });

  @override
  State<PurchaseDeleteDialog> createState() => _PurchaseDeleteDialogState();
}

class _PurchaseDeleteDialogState extends State<PurchaseDeleteDialog> {
  bool _isDeleting = false;
  String? _deleteError;
  final GlobalKey _deleteErrorKey = GlobalKey();

  void _scrollToDeleteError() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final errorContext = _deleteErrorKey.currentContext;
      if (!mounted || errorContext == null) return;
      Scrollable.ensureVisible(
        errorContext,
        duration: const Duration(milliseconds: 250),
        alignment: 0.5,
      );
    });
  }

  void _showInlineDeleteError(String message) {
    setState(() {
      _isDeleting = false;
      _deleteError = message;
    });
    AccessibilityService.announceError(message);
    _scrollToDeleteError();
  }

  Future<void> _handleDelete() async {
    if (_isDeleting) return;

    if (context.read<ConnectivityService>().isOffline) {
      _showInlineDeleteError(MessagePolicy.offlineBlocked('διαγραφή'));
      return;
    }

    setState(() {
      _isDeleting = true;
      _deleteError = null;
    });

    try {
      final outcome = await widget.onDelete(docId: widget.docId);
      if (!mounted) return;
      if (outcome == null) {
        _showInlineDeleteError(MessagePolicy.actionError('διαγραφής αγοράς'));
        return;
      }
      if (ModalRoute.of(context)?.isCurrent ?? false) {
        Navigator.pop(context, outcome);
      } else if (mounted) {
        setState(() => _isDeleting = false);
      }
    } catch (_) {
      if (!mounted) return;
      _showInlineDeleteError(MessagePolicy.actionError('διαγραφής αγοράς'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final brightness = context.brightness;
    final fmt = DateFormat('dd/MM/yyyy');
    final deleteError = _deleteError;
    return PopScope(
      canPop: !_isDeleting,
      child: AlertDialog(
        title: Row(
          children: [
            ExcludeSemantics(
              child: Icon(
                Icons.warning_rounded,
                color: ColorsUI.getError(brightness),
                size: 24,
              ),
            ),
            const SizedBox(width: 8),
            const Expanded(child: Text('Διαγραφή Αγοράς')),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Διαγραφή αγοράς της ${fmt.format(widget.date.toLocal())};\n\n'
                'Το μέσο κόστος θα επανυπολογιστεί αυτόματα.',
              ),
              if (deleteError != null) ...[
                const SizedBox(height: 8),
                Text(
                  deleteError,
                  key: _deleteErrorKey,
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
            onPressed: _isDeleting
                ? null
                : () {
                    if (ModalRoute.of(context)?.isCurrent ?? false) {
                      Navigator.pop(context);
                    }
                  },
            child: const Text('Άκυρο'),
          ),
          ElevatedButton(
            onPressed: _isDeleting ? null : _handleDelete,
            style: ElevatedButton.styleFrom(
              backgroundColor: ColorsUI.getError(brightness),
              foregroundColor: ColorsUI.getOnError(brightness),
            ),
            child: _isDeleting
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 18,
                        height: 18,
                        child: ExcludeSemantics(
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: ColorsUI.getOnError(brightness),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text('Διαγραφή...'),
                    ],
                  )
                : const Text('Διαγραφή'),
          ),
        ],
      ),
    );
  }
}
