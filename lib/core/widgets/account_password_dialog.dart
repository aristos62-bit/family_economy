// ============================================================
// FILE: account_password_dialog.dart
// Path: lib/core/widgets/account_password_dialog.dart
// Ρόλος: Διάλογος κωδικού για reauthentication πριν τη διαγραφή (E90).
// - Κενός κωδικός → inline σφάλμα, ο διάλογος μένει ανοιχτός.
// - Επιστρέφει το **raw** κείμενο (όχι trimmed).
// ============================================================

import 'package:material_ui/material_ui.dart';

import 'package:family_economy/core/accessibility/accessibility_service.dart';
import 'package:family_economy/core/theme/ui_tokens.dart';
import 'package:family_economy/core/utils/account_deletion_policy.dart';

class AccountPasswordDialog extends StatefulWidget {
  const AccountPasswordDialog({
    super.key,
    this.title = AccountDeletionPolicy.passwordPromptTitle,
    this.message = AccountDeletionPolicy.passwordPromptMessage,
    this.label = AccountDeletionPolicy.passwordLabel,
    this.cancelLabel = AccountDeletionPolicy.cancelAction,
    this.confirmLabel = AccountDeletionPolicy.deleteAction,
    this.confirmIsDestructive = true,
    this.validator,
  });

  final String title;
  final String message;
  final String label;
  final String cancelLabel;
  final String confirmLabel;
  final bool confirmIsDestructive;

  /// Προαιρετικός async έλεγχος του κωδικού. Επιστρέφει μήνυμα σφάλματος
  /// για inline εμφάνιση ή `null` όταν ο κωδικός είναι σωστός.
  final Future<String?> Function(String password)? validator;

  /// Επιστρέφει τον κωδικό όπως πληκτρολογήθηκε, ή `null` σε ακύρωση.
  static Future<String?> show(BuildContext context) {
    return showDialog<String>(
      context: context,
      builder: (_) => const AccountPasswordDialog(),
    );
  }

  /// Γενικευμένος διάλογος κωδικού (AUD-009) — ίδια συμπεριφορά/επιστροφή.
  static Future<String?> showWithValidator(
    BuildContext context, {
    required String title,
    required String message,
    required String label,
    required String confirmLabel,
    required Future<String?> Function(String password) validator,
    String cancelLabel = AccountDeletionPolicy.cancelAction,
    bool confirmIsDestructive = false,
  }) {
    return showDialog<String>(
      context: context,
      builder: (_) => AccountPasswordDialog(
        title: title,
        message: message,
        label: label,
        cancelLabel: cancelLabel,
        confirmLabel: confirmLabel,
        confirmIsDestructive: confirmIsDestructive,
        validator: validator,
      ),
    );
  }

  @override
  State<AccountPasswordDialog> createState() => _AccountPasswordDialogState();
}

class _AccountPasswordDialogState extends State<AccountPasswordDialog> {
  final TextEditingController _controller = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;

    final raw = _controller.text;
    if (raw.trim().isEmpty) {
      final error = AccountDeletionPolicy.passwordEmptyMessage;
      setState(() => _error = error);
      AccessibilityService.announceError(error);
      return;
    }

    final validator = widget.validator;
    if (validator == null) {
      Navigator.of(context).pop(raw);
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    final error = await validator(raw);
    if (!mounted) return;

    if (error != null) {
      setState(() {
        _busy = false;
        _error = error;
      });
      AccessibilityService.announceError(error);
      return;
    }

    setState(() => _busy = false);
    if (!mounted) return;
    Navigator.of(context).pop(raw);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.message),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            obscureText: true,
            autofocus: true,
            enabled: !_busy,
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              labelText: widget.label,
              border: const OutlineInputBorder(),
              errorText: _error,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: Text(widget.cancelLabel),
        ),
        TextButton(
          onPressed: _busy ? null : _submit,
          child: _busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(
                  widget.confirmLabel,
                  style: widget.confirmIsDestructive
                      ? TextStyle(
                          color: ColorsUI.getError(context.brightness),
                        )
                      : null,
                ),
        ),
      ],
    );
  }
}
