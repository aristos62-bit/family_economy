// ============================================================
// FILE: startup_error_view.dart
// Path: lib/core/widgets/startup_error_view.dart
// Ρόλος: Κοινή διάταξη οθόνης σφάλματος εκκίνησης.
// Χρησιμοποιείται από το ErrorApp (main.dart) και το AppStart.
// - Scroll: χωρίς overflow σε μεγάλο textScale / μικρές οθόνες.
// - Μία κύρια ενέργεια + προαιρετική δευτερεύουσα.
// ============================================================

import 'package:material_ui/material_ui.dart';

import '../theme/ui_tokens.dart';

class StartupErrorView extends StatelessWidget {
  const StartupErrorView({
    super.key,
    required this.title,
    required this.message,
    required this.primaryLabel,
    required this.onPrimary,
    this.primaryEnabled = true,
    this.details,
    this.icon = Icons.error_outline,
    this.primaryIcon,
    this.secondaryLabel,
    this.onSecondary,
  });

  final String title;
  final String message;

  final String primaryLabel;
  final VoidCallback onPrimary;

  /// `false` = η κύρια ενέργεια είναι απενεργοποιημένη (π.χ. όσο τρέχει
  /// ήδη μια επανάληψη), ώστε να μην πατιέται και να μη δηλώνεται ενεργή
  /// στα semantics.
  final bool primaryEnabled;

  /// Προαιρετικό τεχνικό κείμενο (εμφανίζεται σε monospace πλαίσιο).
  final String? details;

  final IconData icon;

  /// Αν δοθεί, η κύρια ενέργεια γίνεται `ElevatedButton.icon`.
  final IconData? primaryIcon;

  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final showDetails = details != null && details!.trim().isNotEmpty;
    final hasSecondary = secondaryLabel != null && onSecondary != null;

    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ExcludeSemantics(
                child: Icon(
                  icon,
                  size: 80,
                  color: ColorsUI.getError(brightness),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                title,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: ColorsUI.getTextPrimary(brightness),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                message,
                style: TextStyle(
                  fontSize: 16,
                  color: ColorsUI.getTextPrimary(brightness),
                ),
                textAlign: TextAlign.center,
              ),
              if (showDetails) ...[
                const SizedBox(height: 24),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: ColorsUI.getSurface(brightness),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: ColorsUI.getError(brightness)),
                  ),
                  child: Text(
                    details!,
                    style: TextStyle(
                      fontSize: 12,
                      color: ColorsUI.getTextPrimary(brightness),
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 24),
              if (hasSecondary)
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: onSecondary,
                        child: Text(secondaryLabel!),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: _primaryButton(brightness)),
                  ],
                )
              else
                _primaryButton(brightness),
            ],
          ),
        ),
      ),
    );
  }

  Widget _primaryButton(Brightness brightness) {
    final style = ElevatedButton.styleFrom(
      backgroundColor: ColorsUI.getError(brightness),
      foregroundColor: ColorsUI.getOnError(brightness),
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
    );

    final icon = primaryIcon;
    final handler = primaryEnabled ? onPrimary : null;
    if (icon == null) {
      return ElevatedButton(
        onPressed: handler,
        style: style,
        child: Text(primaryLabel),
      );
    }

    return ElevatedButton.icon(
      onPressed: handler,
      icon: Icon(icon),
      label: Text(primaryLabel),
      style: style,
    );
  }
}