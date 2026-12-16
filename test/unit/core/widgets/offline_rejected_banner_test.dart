// ============================================================
// FILE: offline_rejected_banner_test.dart
// Path: test/unit/core/widgets/offline_rejected_banner_test.dart
// Ρόλος: Widget tests του banner μη ολοκληρωμένων κινήσεων (AUD-047).
// Χωρίς Firebase: injectable notifier + uid.
// ============================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:family_economy/core/services/offline_transaction_journal_service.dart';
import 'package:family_economy/core/utils/message_policy.dart';
import 'package:family_economy/core/utils/offline_transaction_journal.dart';
import 'package:family_economy/core/widgets/offline_rejected_banner.dart';

OfflineTransactionJournalEntry _rejected(String txId) =>
    OfflineTransactionJournalEntry(
      txId: txId,
      kind: OfflineTransactionJournalKind.create,
      createdAt: '2026-12-16T10:00:00.000',
      status: OfflineTransactionJournalStatus.rejected,
      rejectReason: OfflineTransactionRejectReason.unknown,
    );

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('κενό -> SizedBox.shrink', (tester) async {
    final notifier = ValueNotifier<List<OfflineTransactionJournalEntry>>(
      const <OfflineTransactionJournalEntry>[],
    );
    addTearDown(notifier.dispose);

    await tester.pumpWidget(
      _wrap(OfflineRejectedBanner(rejected: notifier, uid: 'u1')),
    );

    expect(find.byType(SizedBox), findsWidgets);
    expect(find.text(MessagePolicy.rejectedBannerTitle), findsNothing);
    expect(find.byType(Material), findsWidgets);
    final sizedBoxes = tester.widgetList<SizedBox>(find.byType(SizedBox));
    expect(sizedBoxes.any((b) => b.child == null), isTrue);
  });

  testWidgets('πλήθος, 3 γραμμές, +N', (tester) async {
    final notifier = ValueNotifier<List<OfflineTransactionJournalEntry>>([
      for (var i = 0; i < 5; i++) _rejected('tx$i'),
    ]);
    addTearDown(notifier.dispose);

    await tester.pumpWidget(
      _wrap(OfflineRejectedBanner(rejected: notifier, uid: 'u1')),
    );

    expect(find.text(MessagePolicy.rejectedBannerTitle), findsOneWidget);
    expect(find.text(MessagePolicy.rejectedBannerSubtitle(5)), findsOneWidget);
    expect(find.textContaining('• '), findsNWidgets(3));
    expect(find.text(MessagePolicy.rejectedBannerMore(2)), findsOneWidget);
    expect(find.text(MessagePolicy.rejectedBannerHint), findsOneWidget);
  });

  testWidgets('«Κατάλαβα» καθαρίζει όλα τα rejected', (tester) async {
    final service = OfflineTransactionJournalService.instance;
    for (var i = 0; i < 5; i++) {
      await service.add(
        uid: 'u1',
        txId: 'tx$i',
        kind: OfflineTransactionJournalKind.create,
      );
      await service.markRejected(
        uid: 'u1',
        txId: 'tx$i',
        kind: OfflineTransactionJournalKind.create,
        reason: OfflineTransactionRejectReason.categoryDeleted,
      );
    }
    final notifier = ValueNotifier<List<OfflineTransactionJournalEntry>>(
      await service.rejectedEntries('u1'),
    );
    addTearDown(notifier.dispose);

    await tester.pumpWidget(
      _wrap(OfflineRejectedBanner(rejected: notifier, uid: 'u1')),
    );
    expect(find.text(MessagePolicy.rejectedBannerTitle), findsOneWidget);

    await tester.tap(find.text(MessagePolicy.rejectedBannerAction));
    await tester.pumpAndSettle();

    expect(notifier.value, isEmpty);
    expect(find.text(MessagePolicy.rejectedBannerTitle), findsNothing);
    expect(await service.rejectedEntries('u1'), isEmpty);
  });

  testWidgets('semantics container + liveRegion', (tester) async {
    final notifier = ValueNotifier<List<OfflineTransactionJournalEntry>>(
      [_rejected('tx0')],
    );
    addTearDown(notifier.dispose);

    await tester.pumpWidget(
      _wrap(OfflineRejectedBanner(rejected: notifier, uid: 'u1')),
    );

    final handle = tester.ensureSemantics();
    final node = tester.getSemantics(
      find.text(MessagePolicy.rejectedBannerTitle),
    );
    expect(node, isNotNull);
    final ancestor = find.ancestor(
      of: find.text(MessagePolicy.rejectedBannerTitle),
      matching: find.byType(Semantics),
    );
    expect(ancestor, findsWidgets);
    final semanticsWidgets = tester
        .widgetList<Semantics>(ancestor)
        .where((s) => s.properties.liveRegion == true);
    expect(semanticsWidgets, isNotEmpty);
    handle.dispose();
  });
}
