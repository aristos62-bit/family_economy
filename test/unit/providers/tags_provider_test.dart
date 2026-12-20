// ============================================================
// FILE: tags_provider_test.dart
// Path: test/unit/providers/tags_provider_test.dart
// Ρόλος: E154 — έλεγχος διπλότυπων tag με κοινή ελληνική collation
// (τόνοι/διαλυτικά/τελικό σίγμα/κενά) μέσω FakeFirebaseFirestore.
// ============================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:family_economy/providers/tags_provider.dart';

void main() {
  const userId = 'u1';

  late FakeFirebaseFirestore db;
  final providers = <TagsProvider>[];

  setUp(() {
    db = FakeFirebaseFirestore();
  });

  tearDown(() {
    for (final provider in providers) {
      provider.dispose();
    }
    providers.clear();
  });

  CollectionReference<Map<String, dynamic>> tagsRef() =>
      db.collection('users').doc(userId).collection('tags');

  Future<void> seedTag(String id, String name, {bool deleted = false}) {
    return tagsRef().doc(id).set(<String, dynamic>{
      'user_id': userId,
      'name': name,
      'color': '#6750A4',
      'created_at': Timestamp.fromDate(DateTime(2026, 12, 1)),
      'updated_at': Timestamp.fromDate(DateTime(2026, 12, 1)),
      'deleted': deleted,
    });
  }

  Future<TagsProvider> loadedProvider() async {
    final provider = TagsProvider(userId: userId, db: db);
    providers.add(provider);
    await pumpEventQueue();
    return provider;
  }

  group('E154 createTag duplicate', () {
    test('«ΚΑΦΕΣ»/κενά όταν υπάρχει «Καφές» → απόρριψη χωρίς write', () async {
      await seedTag('t1', 'Καφές');
      final provider = await loadedProvider();

      final duplicate = await provider.createTag(
        name: '  ΚΑΦΕΣ  ',
        color: '#4CAF50',
      );
      expect(duplicate, isNull);
      expect(provider.error, 'Το tag "ΚΑΦΕΣ" υπάρχει ήδη');

      final decomposed = await provider.createTag(
        name: 'Καφε\u0301ς',
        color: '#4CAF50',
      );
      expect(decomposed, isNull);
      expect(provider.error, 'Το tag "Καφε\u0301ς" υπάρχει ήδη');

      expect(provider.tags, hasLength(1));
      final snapshot = await tagsRef().get();
      expect(snapshot.docs, hasLength(1));
    });

    test('διαφορετική λέξη («Καφέ») επιτρέπεται', () async {
      await seedTag('t1', 'Καφές');
      final provider = await loadedProvider();

      final created = await provider.createTag(name: 'Καφέ', color: '#4CAF50');
      expect(created, isNotNull);
      expect(provider.error, isNull);
      expect(provider.tags.map((t) => t.name), containsAll(['Καφές', 'Καφέ']));
    });

    test('διαγραμμένο tag δεν μπλοκάρει νέο ίδιο όνομα', () async {
      await seedTag('t-del', 'Καφές', deleted: true);
      final provider = await loadedProvider();

      final created = await provider.createTag(name: 'ΚΑΦΕΣ', color: '#4CAF50');
      expect(created, isNotNull);
      expect(provider.error, isNull);
    });
  });

  group('E154 updateTag duplicate', () {
    test('άλλο tag με ίδιο όνομα collation → απόρριψη χωρίς αλλαγή', () async {
      await seedTag('t1', 'Καφές');
      await seedTag('t2', 'Νερό');
      final provider = await loadedProvider();

      final ok = await provider.updateTag(uuid: 't2', name: 'ΚΑΦΕΣ');
      expect(ok, isFalse);
      expect(provider.error, 'Το tag "ΚΑΦΕΣ" υπάρχει ήδη');
      expect(provider.tags.firstWhere((t) => t.uuid == 't2').name, 'Νερό');

      final doc = await tagsRef().doc('t2').get();
      expect(doc.data()!['name'], 'Νερό');
    });

    test('ίδιο tag με αλλαγή μόνο τόνου/κεφαλαίων → επιτρέπεται', () async {
      await seedTag('t1', 'Καφές');
      final provider = await loadedProvider();

      final ok = await provider.updateTag(uuid: 't1', name: 'ΚΑΦΕΣ');
      expect(ok, isTrue);
      expect(provider.error, isNull);
      expect(provider.tags.single.name, 'ΚΑΦΕΣ');
    });
  });
}
