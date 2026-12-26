import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:family_economy/core/services/connectivity_service.dart';
import 'package:family_economy/core/theme/ui_tokens.dart';
import 'package:family_economy/core/data/user_doc_policy.dart';
import 'package:family_economy/core/messaging/app_messenger.dart';
import 'package:family_economy/core/utils/currency_formatter.dart';
import 'package:family_economy/core/utils/message_policy.dart';
import 'package:family_economy/core/utils/number_display.dart';
import 'package:family_economy/core/utils/write_outcome.dart';
import 'purchase_edit_dialog.dart';

typedef SavePurchaseEditCallback =
    Future<WriteOutcome?> Function(
      String userId, {
      required String docId,
      required DateTime newDate,
      required double newPrice,
      required double newLiters,
      required void Function(Object error) onLateError,
    });

class PurchaseHistorySheet extends StatelessWidget {
  final String userId;
  final Future<void> Function(String userId, {double litersDelta})
  onRecalculateAvgCost;
  final SavePurchaseEditCallback onSaveEdit;

  const PurchaseHistorySheet({
    super.key,
    required this.userId,
    required this.onRecalculateAvgCost,
    required this.onSaveEdit,
  });

  @override
  Widget build(BuildContext context) {
    final brightness = context.brightness;
    final fmt = DateFormat('dd/MM/yyyy');

    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      minChildSize: 0.4,
      maxChildSize: 0.92,
      expand: false,
      builder: (_, scrollCtrl) {
        // E162: τοπικός messenger, ώστε τα SnackBars να φαίνονται πάνω από
        // το modal sheet και όχι πίσω του.
        return ScaffoldMessenger(
          child: Scaffold(
            backgroundColor: Colors.transparent,
            resizeToAvoidBottomInset: false,
            body: Builder(
              builder: (context) {
                return Column(
          children: [
            // Handle
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 4),
              child: ExcludeSemantics(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: ColorsUI.getDivider(brightness),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ),
            // Title
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  ExcludeSemantics(
                    child: Icon(
                      Icons.history_rounded,
                      color: ColorsUI.getPrimary(brightness),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Ιστορικό Αγορών Πετρελαίου',
                      style: TypographyUI.titleMedium(brightness),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Κλείσιμο',
                    onPressed: () => Navigator.pop(context),
                    icon: ExcludeSemantics(
                      child: Icon(
                        Icons.close,
                        color: ColorsUI.getTextSecondary(brightness),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            ExcludeSemantics(
              child: Divider(color: ColorsUI.getDivider(brightness), height: 1),
            ),
            // List
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .doc(userId)
                    .collection('oil_purchases')
                    .orderBy('purchase_date', descending: true)
                    .snapshots(),
                builder: (ctx, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return Semantics(
                      liveRegion: true,
                      label: 'Φόρτωση ιστορικού αγορών.',
                      child: Center(
                        child: ExcludeSemantics(
                          child: CircularProgressIndicator(
                            color: ColorsUI.getPrimary(brightness),
                          ),
                        ),
                      ),
                    );
                  }

                  final docs = snap.data?.docs ?? [];

                  if (docs.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(
                            'Δεν υπάρχουν καταχωρημένες αγορές.',
                            style: TypographyUI.bodyMedium(brightness).copyWith(
                              color: ColorsUI.getTextSecondary(brightness),
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    controller: scrollCtrl,
                    padding: const EdgeInsets.all(16),
                    itemCount: docs.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (ctx, i) {
                      final doc = docs[i];
                      final data = doc.data() as Map<String, dynamic>;
                      final date =
                          DateTime.tryParse(
                            data['purchase_date'] as String? ?? '',
                          ) ??
                          DateTime.now();
                      final price = (data['price_per_liter'] as num).toDouble();
                      final liters = (data['liters'] as num).toDouble();

                      return Semantics(
                        label:
                            '${fmt.format(date.toLocal())}, '
                            '${NumberDisplay.quantity(liters, decimals: 1, unit: 'λίτρα')}, '
                            '${NumberDisplay.rate(price, decimals: 3, unit: 'ευρώ ανά λίτρο')}',
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: ColorsUI.getCard(brightness),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: ColorsUI.getBorder(brightness),
                            ),
                          ),
                          child: Row(
                            children: [
                              ExcludeSemantics(
                                child: Icon(
                                  Icons.local_gas_station_rounded,
                                  color: ColorsUI.getPrimary(brightness),
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      fmt.format(date.toLocal()),
                                      style: TypographyUI.labelMedium(
                                        brightness,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${NumberDisplay.quantity(liters, decimals: 1, unit: 'λίτρα')}'
                                      '  •  '
                                      '${NumberDisplay.rate(price, decimals: 3, unit: '€/λίτρο')}'
                                      '  •  '
                                      '${CurrencyFormatter.format(liters * price)}',
                                      style: TypographyUI.bodySmall(brightness)
                                          .copyWith(
                                            color: ColorsUI.getTextSecondary(
                                              brightness,
                                            ),
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: ExcludeSemantics(
                                  child: Icon(
                                    Icons.edit_rounded,
                                    size: 20,
                                    color: ColorsUI.getPrimary(brightness),
                                  ),
                                ),
                                onPressed: () => _showEditPurchaseDialog(
                                  context,
                                  docId: doc.id,
                                  currentDate: date,
                                  currentPrice: price,
                                  currentLiters: liters,
                                ),
                              ),
                              IconButton(
                                icon: ExcludeSemantics(
                                  child: Icon(
                                    Icons.delete_outline_rounded,
                                    size: 20,
                                    color: ColorsUI.getError(brightness),
                                  ),
                                ),
                                onPressed: () => _confirmDeletePurchase(
                                  context,
                                  docId: doc.id,
                                  userId: userId,
                                  date: date,
                                  liters: liters,
                                  isLatest: i == 0,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }

  Future<void> _showEditPurchaseDialog(
    BuildContext context, {
    required String docId,
    required DateTime currentDate,
    required double currentPrice,
    required double currentLiters,
  }) async {
    final localMessenger = ScaffoldMessenger.maybeOf(context);
    final rootContext = Navigator.of(context).context;
    final rootMessenger = ScaffoldMessenger.maybeOf(rootContext);

    void showLateError(Object error) {
      final denied =
          error is FirebaseException &&
          UserDocPolicy.writeErrorKind(error.code) == WriteErrorKind.denied;
      final text = denied
          ? MessagePolicy.writeDenied
          : MessagePolicy.fromError(error, action: 'αποθήκευσης αγοράς');
      if (localMessenger != null &&
          localMessenger.mounted &&
          context.mounted) {
        AppMessenger.error(
          context,
          text,
          messenger: localMessenger,
        );
      } else if (rootMessenger != null && rootMessenger.mounted) {
        AppMessenger.error(rootContext, text, messenger: rootMessenger);
      }
    }

    final outcome = await showDialog<WriteOutcome?>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PurchaseEditDialog(
        docId: docId,
        initialDate: currentDate,
        initialPrice: currentPrice,
        initialLiters: currentLiters,
        onSaveEdit: ({
          required docId,
          required newDate,
          required newPrice,
          required newLiters,
        }) => onSaveEdit(
          userId,
          docId: docId,
          newDate: newDate,
          newPrice: newPrice,
          newLiters: newLiters,
          onLateError: showLateError,
        ),
      ),
    );
    if (!context.mounted || outcome == null) return;
    AppMessenger.showWriteOutcome(
      context,
      WriteOutcomeResult.single(outcome),
      successText: 'Η αγορά ενημερώθηκε.',
      failureAction: 'αποθήκευσης αγοράς',
    );
  }

  void _confirmDeletePurchase(
    BuildContext context, {
    required String docId,
    required String userId,
    required DateTime date,
    required double liters,
    required bool isLatest,
  }) {
    final brightness = context.brightness;
    final fmt = DateFormat('dd/MM/yyyy');

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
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
        content: Text(
          'Διαγραφή αγοράς της ${fmt.format(date.toLocal())};\n\nΤο μέσο κόστος θα επανυπολογιστεί αυτόματα.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Άκυρο'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(dialogCtx);
              if (!context.mounted) return;
              if (context.read<ConnectivityService>().isOffline) {
                AppMessenger.warning(
                  context,
                  MessagePolicy.offlineBlocked('διαγραφή'),
                );
                return;
              }
              var deleted = false;
              try {
                await FirebaseFirestore.instance
                    .collection('users')
                    .doc(userId)
                    .collection('oil_purchases')
                    .doc(docId)
                    .delete();
                deleted = true;
                await onRecalculateAvgCost(
                  userId,
                  litersDelta: isLatest ? -liters : 0,
                );
                if (context.mounted) {
                  AppMessenger.success(context, 'Η αγορά διαγράφηκε.');
                }
              } catch (e) {
                if (context.mounted) {
                  AppMessenger.error(
                    context,
                    deleted
                        ? 'Η αγορά διαγράφηκε, αλλά δεν ενημερώθηκε το μέσο κόστος.'
                        : MessagePolicy.fromError(
                            e,
                            action: 'διαγραφής αγοράς',
                          ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: ColorsUI.getError(brightness),
              foregroundColor: ColorsUI.getOnError(brightness),
            ),
            child: const Text('Διαγραφή'),
          ),
        ],
      ),
    );
  }
}
