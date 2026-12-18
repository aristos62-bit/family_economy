import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:family_economy/core/services/connectivity_service.dart';
import 'package:family_economy/core/theme/ui_tokens.dart';

class OfflineAppBarChip extends StatelessWidget {
  const OfflineAppBarChip({super.key});

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    return Consumer<ConnectivityService>(
      builder: (context, connectivity, _) {
        // εδώ μπορείς να κρατήσεις init check αν θες
        final show = connectivity.isInitialized && connectivity.isOffline;

        if (!show) return const SizedBox.shrink();

        return Container(
          height: 22,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: ColorsUI.getOnPrimary(brightness),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: ColorsUI.getPrimary(brightness)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.wifi_off_rounded,
                size: 14,
                color: ColorsUI.getWarning(brightness),
              ),
              const SizedBox(width: 6),
              Text(
                'OFFLINE',
                style: TextStyle(
                  color: ColorsUI.getPrimary(brightness),
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  decoration: TextDecoration.none,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
