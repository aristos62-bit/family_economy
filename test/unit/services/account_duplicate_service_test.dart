// ============================================================
// FILE: account_duplicate_service_test.dart
// Path: test/unit/services/account_duplicate_service_test.dart
// Ρόλος: E154 — έλεγχος διπλότυπων ονομάτων λογαριασμού με κοινή
// ελληνική collation (ενεργοί + διεγραμμένοι).
// ============================================================

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:family_economy/providers/accounts_provider.dart';
import 'package:family_economy/services/account_duplicate_service.dart';

class _FakeAccountsProvider extends AccountsProvider {
  _FakeAccountsProvider(this._accountsList) : super(userId: '');

  final List<AccountModel> _accountsList;

  @override
  List<AccountModel> get accounts => _accountsList;
}

AccountModel _account({required String uuid, required String name}) {
  return AccountModel(
    uuid: uuid,
    userId: 'u1',
    name: name,
    initialBalance: 0,
    currentBalance: 0,
    currency: 'EUR',
    accountType: 'cash',
    isActive: true,
    displayOrder: 1,
    createdAt: DateTime(2026, 1, 1),
    updatedAt: DateTime(2026, 1, 1),
    deleted: false,
  );
}

void main() {
  const userId = 'u1';
  final service = AccountDuplicateService.instance;

  testWidgets('E154 activeAccountNameExists με ελληνική collation', (
    tester,
  ) async {
    final provider = _FakeAccountsProvider([
      _account(uuid: 'a1', name: 'Καφές'),
      _account(uuid: 'a2', name: 'Νερό'),
    ]);
    late BuildContext ctx;

    await tester.pumpWidget(
      ChangeNotifierProvider<AccountsProvider>.value(
        value: provider,
        child: Builder(
          builder: (context) {
            ctx = context;
            return const SizedBox();
          },
        ),
      ),
    );

    expect(service.activeAccountNameExists(ctx, 'ΚΑΦΕΣ'), isTrue);
    expect(service.activeAccountNameExists(ctx, ' καφές '), isTrue);
    expect(service.activeAccountNameExists(ctx, 'Καφε\u0301ς'), isTrue);
    expect(service.activeAccountNameExists(ctx, 'Καφέ'), isFalse);
    expect(
      service.activeAccountNameExists(ctx, 'ΚΑΦΕΣ', excludeUuid: 'a1'),
      isFalse,
    );
    expect(service.activeAccountNameExists(ctx, 'ΝΕΡΟ'), isTrue);
  });

  group('E154 findDeletedAccountByName', () {
    late FakeFirebaseFirestore db;

    setUp(() {
      db = FakeFirebaseFirestore();
    });

    Future<void> seedAccount(
      String id,
      String name, {
      required bool deleted,
      double initialBalance = 10,
      double currentBalance = 12.5,
    }) {
      return db
          .collection('users')
          .doc(userId)
          .collection('accounts')
          .doc(id)
          .set(<String, dynamic>{
            'name': name,
            'currency': 'EUR',
            'initial_balance': initialBalance,
            'current_balance': currentBalance,
            'deleted': deleted,
          });
    }

    test('βρίσκει διεγραμμένο «ΚΑΦΕΣ» για «καφές» (ίδιο όνομα)', () async {
      await seedAccount('d1', ' ΚΑΦΕΣ ', deleted: true);
      await seedAccount('a1', 'Καφές', deleted: false);

      final result = await service.findDeletedAccountByName(
        userId,
        'καφές',
        db: db,
      );
      expect(result, isNotNull);
      expect(result!.uuid, 'd1');
      expect(result.name, 'ΚΑΦΕΣ');
      expect(result.currency, 'EUR');
      expect(result.initialBalance, 10);
      expect(result.currentBalance, 12.5);
    });

    test('διαφορετική λέξη «καφέ» ή κενό όνομα → null', () async {
      await seedAccount('d1', 'Καφές', deleted: true);

      expect(
        await service.findDeletedAccountByName(userId, 'καφέ', db: db),
        isNull,
      );
      expect(
        await service.findDeletedAccountByName(userId, '   ', db: db),
        isNull,
      );
    });

    test('μη διεγραμμένος με ίδιο όνομα αγνοείται', () async {
      await seedAccount('a1', 'Καφές', deleted: false);

      expect(
        await service.findDeletedAccountByName(userId, 'ΚΑΦΕΣ', db: db),
        isNull,
      );
    });
  });
}
