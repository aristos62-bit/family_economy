// ============================================================
// FILE: category_writes_guard_test.dart
// Path: test/unit/architecture/category_writes_guard_test.dart
// Ρόλος: E150 — αρχιτεκτονικός φύλακας εγγραφών σε categories/subcategories:
// - κανένα UI/άλλο αρχείο δεν γράφει απευθείας σε categories/subcategories,
// - επιτρεπτές εξαιρέσεις: categories_provider, onboarding_service,
//   scheduled_transactions_service, database_cleanup_service, καθώς και το
//   system transfer write του transactions_actions_service (με ρητά markers),
// - checklist διατήρησης: inline `errorText: _nameError`, maxLength policy,
//   provider-based control flow στις σελίδες κατηγοριών.
// ============================================================

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

class _Violation {
  const _Violation(this.path, this.excerpt, this.reason);

  final String path;
  final String excerpt;
  final String reason;

  @override
  String toString() => '$path: $reason -> $excerpt';
}

/// Εξαιρέσεις: αρχεία που νόμιμα γράφουν κατηγορίες/υποκατηγορίες.
const Set<String> _allowedFiles = <String>{
  'lib/providers/categories_provider.dart',
  'lib/services/onboarding_service.dart',
  'lib/services/scheduled_transactions_service.dart',
  'lib/core/services/database_cleanup_service.dart',
};

const String _transactionsActionsServicePath =
    'lib/core/services/transactions_actions_service.dart';

final RegExp _categoryCollection = RegExp(
  r'''\.collection\(\s*['"](?:categories|subcategories)['"]\s*\)''',
);

final RegExp _writeCall = RegExp(
  r'\.(?:set|update|delete|add)\s*\(',
);

String _stripLineComments(String source) {
  return source
      .split('\n')
      .map((line) {
        final index = line.indexOf('//');
        return index < 0 ? line : line.substring(0, index);
      })
      .join('\n');
}

bool _isTransferSystemWrite(String statement) {
  return statement.contains("'type': 'transfer'") &&
      statement.contains("'is_system': true") &&
      statement.contains('SetOptions(merge: true)');
}

/// Επιστρέφει τις παραβάσεις για ένα αρχείο-πηγή [path] με περιεχόμενο
/// [source]. Καθαρή συνάρτηση ώστε να ελέγχεται με self-test fixtures.
List<_Violation> _scanSource(String path, String source) {
  final violations = <_Violation>[];
  final cleaned = _stripLineComments(source);
  final statements = cleaned.split(';');

  for (final statement in statements) {
    if (!_categoryCollection.hasMatch(statement)) continue;
    if (!_writeCall.hasMatch(statement)) continue;
    if (_allowedFiles.contains(path)) continue;
    if (path == _transactionsActionsServicePath &&
        _isTransferSystemWrite(statement)) {
      continue;
    }

    final compact = statement.replaceAll(RegExp(r'\s+'), ' ').trim();
    final excerpt =
        compact.length > 140 ? '${compact.substring(0, 140)}…' : compact;
    violations.add(
      _Violation(
        path,
        excerpt,
        'απευθείας εγγραφή σε categories/subcategories εκτός provider',
      ),
    );
  }

  return violations;
}

List<File> _dartFiles(String root) => Directory(root)
    .listSync(recursive: true)
    .whereType<File>()
    .where((file) => file.path.endsWith('.dart'))
    .toList();

String _relativePath(Directory root, File file) {
  final separator = Platform.pathSeparator;
  final rootPath = root.absolute.path;
  final prefix = rootPath.endsWith(separator)
      ? rootPath
      : '$rootPath$separator';
  final filePath = file.absolute.path;
  if (!filePath.startsWith(prefix)) return filePath.replaceAll(separator, '/');
  return filePath
      .substring(prefix.length)
      .replaceAll(separator, '/');
}

void main() {
  test('E150: καμία απευθείας εγγραφή σε categories/subcategories στο lib/', () {
    final root = Directory.current;
    final violations = <_Violation>[];

    for (final file in _dartFiles('lib')) {
      final relative = _relativePath(root, file);
      violations.addAll(
        _scanSource(relative, file.readAsStringSync()),
      );
    }

    expect(violations, isEmpty, reason: violations.join('\n'));
  });

  test('E150: ο provider είναι η μοναδική δημόσια πύλη εγγραφής κατηγοριών', () {
    final source = File(
      'lib/providers/categories_provider.dart',
    ).readAsStringSync();

    for (final method in <String>[
      'createCategory',
      'createSubcategory',
      'updateCategory',
      'updateSubcategory',
      'deleteCategory',
      'deleteSubcategory',
      'checkCanDelete',
    ]) {
      expect(
        source.contains('Future<CategoryWriteResult> $method(') ||
            source.contains('Future<CategoryDeleteDecision> $method('),
        isTrue,
        reason: 'Λείπει η μέθοδος $method από τον CategoriesProvider',
      );
    }
  });

  test('E150: checklist διατήρησης inline validation & maxLength', () {
    final source = File(
      'lib/presentation/dialogs/edit_category_dialog.dart',
    ).readAsStringSync();

    for (final marker in <String>[
      'errorText: _nameError',
      'maxLength: CategoryLifecyclePolicy.maxNameLength',
      'CategoryNameValidation.validate(',
    ]) {
      expect(
        source.contains(marker),
        isTrue,
        reason: 'edit_category_dialog.dart: λείπει $marker',
      );
    }
  });

  test('E150: checklist διατήρησης ροής στις σελίδες κατηγοριών', () {
    const pages = <String>[
      'lib/presentation/screens/categories/expense_categories_page.dart',
      'lib/presentation/screens/categories/income_categories_page.dart',
    ];

    for (final path in pages) {
      final source = File(path).readAsStringSync();
      for (final marker in <String>[
        'category_lifecycle_policy.dart',
        'final Set<String> _checkingIds',
        '_checkingIds.add',
        '_checkingIds.remove',
        'provider.checkCanDelete(',
        'provider.createCategory(',
        'provider.createSubcategory(',
        'provider.updateCategory(',
        'provider.updateSubcategory(',
        'provider.deleteCategory(',
        'provider.deleteSubcategory(',
        'deleteDecision:',
        'result.rejection',
        'rejection.message',
        'showWriteOutcome',
      ]) {
        expect(
          source.contains(marker),
          isTrue,
          reason: '$path: λείπει $marker',
        );
      }
      for (final forbidden in <String>[
        'FirebaseFirestore',
        'ConnectivityService',
        'MessagePolicy',
        // E150 fix: το State.context είναι πάνω από το ChangeNotifierProvider
        // της σελίδας — οι handlers παίρνουν provider από το Consumer.
        'context.read<CategoriesProvider>',
      ]) {
        expect(
          source.contains(forbidden),
          isFalse,
          reason: '$path: δεν πρέπει να χρησιμοποιεί $forbidden',
        );
      }
    }
  });

  group('E150: self-tests του guard', () {
    test('πιάνει απευθείας update/set/delete/add σε categories/subcategories', () {
      const fixtures = <String>[
        "db.collection('users').doc(uid).collection('categories').doc(id).update({'name': 'x'});",
        "ref.collection('subcategories').doc(subId).set({'name': 'x'});",
        "batch.set(db.collection('users').doc(uid).collection('categories').doc(id), {'name': 'x'});",
        "db.collection('users').doc(uid).collection('categories').doc(id).delete();",
        "db.collection('users').doc(uid).collection('categories').add({'name': 'x'});",
        "db.collection(\"categories\").doc(id).update({'deleted': true});",
      ];

      for (final fixture in fixtures) {
        final violations = _scanSource('lib/presentation/demo.dart', fixture);
        expect(
          violations,
          hasLength(1),
          reason: 'Το guard δεν έπιασε: $fixture',
        );
      }
    });

    test('δεν πιάνει reads ή σχόλια', () {
      const fixtures = <String>[
        "db.collection('users').doc(uid).collection('categories').where('deleted', isEqualTo: false).snapshots();",
        "final doc = await db.collection('categories').doc(id).get();",
        "final subs = ref.collection('subcategories');",
        "// db.collection('categories').doc(id).update({'deleted': true});",
        "// παλιό: ref.collection('subcategories').doc(subId).set({});",
      ];

      for (final fixture in fixtures) {
        expect(
          _scanSource('lib/presentation/demo.dart', fixture),
          isEmpty,
          reason: 'Λάθος θετικό για: $fixture',
        );
      }
    });

    test('επιτρέπει μόνο το system transfer write του transactions_actions_service', () {
      const transferWrite = '''
final batch = db.batch();
batch.set(
  db.collection('users').doc(uid).collection('categories').doc(categoryUuid),
  {
    'user_id': uid,
    'name': 'Μεταφορά',
    'type': 'transfer',
    'is_system': true,
  },
  SetOptions(merge: true),
);
''';
      expect(
        _scanSource(_transactionsActionsServicePath, transferWrite),
        isEmpty,
      );

      const normalWrite =
          "db.collection('users').doc(uid).collection('categories').doc(id).update({'name': 'x'});";
      expect(
        _scanSource(_transactionsActionsServicePath, normalWrite),
        hasLength(1),
      );
    });

    test('επιτρέπει μόνο τα δηλωμένα αρχεία-εξαιρέσεις', () {
      const write =
          "db.collection('users').doc(uid).collection('categories').doc(id).update({'name': 'x'});";
      for (final path in _allowedFiles) {
        expect(_scanSource(path, write), isEmpty, reason: path);
      }
      expect(
        _scanSource('lib/presentation/other.dart', write),
        hasLength(1),
      );
    });
  });
}
