// ============================================================
// FILE: offline_rejected_banner.dart
// Path: lib/core/widgets/offline_rejected_banner.dart
// Ρόλος: Μόνιμο banner για τις κινήσεις που δεν ολοκληρώθηκαν
// στον διακομιστή (AUD-047 / E120).
// - Διαβάζει το [OfflineTransactionReconciler.rejected] notifier.
// - «Κατάλαβα» καθαρίζει όλα τα rejected (και το journal).
// - Χωρίς Firebase στο widget: δεκτό injectable notifier + uid.
// ============================================================

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'package:family_economy/core/services/offline_transaction_journal_service.dart';
import 'package:family_economy/core/services/offline_transaction_reconciler.dart';
import 'package:family_economy/core/session/session_scope.dart';
import 'package:family_economy/core/theme/ui_tokens.dart';
import 'package:family_economy/core/utils/message_policy.dart';
import 'package:family_economy/core/utils/offline_transaction_journal.dart';

class OfflineRejectedBanner extends StatelessWidget {
  const OfflineRejectedBanner({super.key, this.rejected, this.uid});

  /// Injectable για tests· default το singleton notifier του reconciler.
  final ValueListenable<List<OfflineTransactionJournalEntry>>? rejected;

  /// Injectable για tests· default από το [SessionScope].
  final String? uid;

  static const int maxVisibleLines = 3;

  @override
  Widget build(BuildContext context) {
    final listenable =
        rejected ?? OfflineTransactionReconciler.instance.rejected;
    final brightness = Theme.of(context).brightness;
    final resolvedUid = uid ?? context.sessionOrNull?.userId;

    return ValueListenableBuilder<List<OfflineTransactionJournalEntry>>(
      valueListenable: listenable,
      builder: (context, entries, _) {
        if (entries.isEmpty) return const SizedBox.shrink();

        final visible = entries.take(maxVisibleLines).toList();
        final remaining = entries.length - visible.length;
        final background = ColorsUI.getWarning(brightness);
        final foreground = MessagePolicy.foregroundFor(background);

        return Semantics(
          container: true,
          liveRegion: true,
          child: Material(
            color: background,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: MessagePolicy.wideWidth,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Icon(
                            MessagePolicy.iconFor(MessageKind.warning),
                            color: foreground,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              MessagePolicy.rejectedBannerTitle,
                              style: TypographyUI.titleSmall(
                                brightness,
                              ).copyWith(color: foreground),
                            ),
                          ),
                          TextButton(
                            onPressed: () => _clear(listenable, resolvedUid),
                            style: TextButton.styleFrom(
                              foregroundColor: foreground,
                            ),
                            child: const Text(
                              MessagePolicy.rejectedBannerAction,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        MessagePolicy.rejectedBannerSubtitle(entries.length),
                        style: TypographyUI.bodySmall(
                          brightness,
                        ).copyWith(color: foreground),
                      ),
                      const SizedBox(height: 4),
                      for (final entry in visible)
                        Text(
                          '• ${MessagePolicy.rejectedEntryLine(entry)}',
                          style: TypographyUI.bodySmall(
                            brightness,
                          ).copyWith(color: foreground),
                        ),
                      if (remaining > 0)
                        Text(
                          MessagePolicy.rejectedBannerMore(remaining),
                          style: TypographyUI.bodySmall(
                            brightness,
                          ).copyWith(color: foreground),
                        ),
                      const SizedBox(height: 4),
                      Text(
                        MessagePolicy.rejectedBannerHint,
                        style: TypographyUI.bodySmall(
                          brightness,
                        ).copyWith(color: foreground),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _clear(
    ValueListenable<List<OfflineTransactionJournalEntry>> listenable,
    String? resolvedUid,
  ) {
    final id = (resolvedUid ?? '').trim();
    if (id.isNotEmpty) {
      unawaited(OfflineTransactionJournalService.instance.clearRejected(id));
    }
    final notifier = listenable;
    if (notifier is ValueNotifier<List<OfflineTransactionJournalEntry>>) {
      notifier.value = const <OfflineTransactionJournalEntry>[];
    }
  }
}
