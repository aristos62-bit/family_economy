// ============================================================
// FILE: privacy_shield.dart
// Path: lib/core/widgets/privacy_shield.dart
// Ρόλος: Αδιαφανές κάλυμμα όταν η εφαρμογή δεν είναι ορατή (AUD-017).
// - Ορατή: επιστρέφει το child αναλλοίωτο.
// - Μη ορατή: κρύβει το περιεχόμενο από χειρισμό και screen reader.
// - Κανένα κουμπί/focusable, καμία ανακοίνωση, κανένα δεδομένο.
// ============================================================

import 'package:material_ui/material_ui.dart';

import 'package:family_economy/core/services/session_lock_service.dart';

class PrivacyShield extends StatelessWidget {
  const PrivacyShield({super.key, required this.child});

  /// Κείμενο του καλύμματος — σταθερό, χωρίς δεδομένα χρήστη.
  static const String title = 'Κρυμμένο περιεχόμενο';

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: SessionLockService.instance.obscured,
      builder: (context, obscured, _) {
        if (!obscured) return child;

        return Stack(
          fit: StackFit.expand,
          children: [
            ExcludeSemantics(child: IgnorePointer(child: child)),
            const _ShieldCover(),
          ],
        );
      },
    );
  }
}

class _ShieldCover extends StatelessWidget {
  const _ShieldCover();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Material(
      color: colors.surface,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(
              child: Icon(
                Icons.lock_outline,
                size: 48,
                color: colors.primary,
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                PrivacyShield.title,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
