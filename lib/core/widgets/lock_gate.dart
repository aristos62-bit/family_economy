// ============================================================
// FILE: lock_gate.dart
// Path: lib/core/widgets/lock_gate.dart
// Ρόλος: Αδιαφανές overlay πάνω από τον Navigator όταν η εφαρμογή
// είναι κλειδωμένη (E109).
// - Ξεκλείδωτο: επιστρέφει το child ως έχει (μηδενική αλλαγή ροής).
// - Κλειδωμένο: κρύβει το περιεχόμενο από χειρισμό και screen reader.
// ============================================================

import 'package:material_ui/material_ui.dart';

import 'package:family_economy/core/services/session_lock_service.dart';
import 'package:family_economy/core/utils/app_lock_policy.dart';

class LockGate extends StatelessWidget {
  const LockGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final service = SessionLockService.instance;

    return ValueListenableBuilder<bool>(
      valueListenable: service.locked,
      builder: (context, locked, _) {
        if (!locked) return child;

        return Stack(
          fit: StackFit.expand,
          children: [
            ExcludeSemantics(child: IgnorePointer(child: child)),
            _LockedScreen(service: service),
          ],
        );
      },
    );
  }
}

class _LockedScreen extends StatelessWidget {
  const _LockedScreen({required this.service});

  final SessionLockService service;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Material(
      color: colors.surface,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ExcludeSemantics(
                    child: Icon(
                      Icons.lock_outline,
                      size: 64,
                      color: colors.primary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Semantics(
                    header: true,
                    child: Text(
                      AppLockPolicy.title,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    AppLockPolicy.message,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium,
                  ),
                  ValueListenableBuilder<String?>(
                    valueListenable: service.lastError,
                    builder: (context, error, _) {
                      if (error == null) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(
                            error,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: colors.error),
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: service.unlock,
                      icon: const Icon(Icons.fingerprint),
                      label: const Text(AppLockPolicy.unlockLabel),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton(
                      onPressed: service.requestSignOut,
                      child: const Text(AppLockPolicy.signOutLabel),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
