// ============================================================
// FILE: tag_selector_widget_test.dart
// Path: test/unit/core/widgets/tag_selector_widget_test.dart
// Ρόλος: E147 — chips/palette/preview με opaque blend + tokens
// contrast (light/dark).
// ============================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:family_economy/core/theme/ui_tokens.dart';
import 'package:family_economy/core/widgets/tag_selector_widget.dart';
import 'package:family_economy/providers/tags_provider.dart';

class _FakeTagsProvider extends TagsProvider {
  _FakeTagsProvider(this._tags) : super(userId: '');

  final List<TagModel> _tags;

  @override
  bool get loading => false;

  @override
  List<TagModel> get tags => _tags;

  @override
  String? get error => null;
}

class _DuplicateTagProvider extends _FakeTagsProvider {
  _DuplicateTagProvider(super.tags);

  String? _err;
  int clearErrorCalls = 0;

  @override
  String? get error => _err;

  @override
  void clearError() {
    _err = null;
    clearErrorCalls++;
  }

  @override
  Future<String?> createTag({
    required String name,
    required String color,
  }) async {
    _err = 'Το tag "$name" υπάρχει ήδη';
    return null;
  }
}

TagModel _tag(String uuid, String name, String color) => TagModel(
  uuid: uuid,
  userId: 'u1',
  name: name,
  color: color,
  createdAt: DateTime(2026, 12, 18),
  updatedAt: DateTime(2026, 12, 18),
);

Widget _host({
  required Brightness brightness,
  required TagsProvider tagsProvider,
  required List<String> selectedTagIds,
}) {
  return ChangeNotifierProvider<TagsProvider>.value(
    value: tagsProvider,
    child: MaterialApp(
      theme: ThemeData(brightness: brightness),
      home: Scaffold(
        body: TagSelectorWidget(
          selectedTagIds: selectedTagIds,
          onChanged: (_) {},
        ),
      ),
    ),
  );
}

BoxDecoration _asBoxDecoration(Decoration? decoration) {
  expect(decoration, isA<BoxDecoration>());
  return decoration! as BoxDecoration;
}

void main() {
  testWidgets('E147: selected/unselected chips opaque + ≥4.5:1 light/dark', (
    tester,
  ) async {
    final tags = <TagModel>[
      _tag('t1', 'Κίτρινο tag', '#FFEB3B'),
      _tag('t2', 'Κόκκινο tag', '#C62828'),
      _tag('t3', 'Σκούρο tag', '#1C1B1F'),
    ];
    const selectedIds = <String>['t1'];

    for (final brightness in Brightness.values) {
      final provider = _FakeTagsProvider(tags);
      addTearDown(provider.dispose);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        _host(
          brightness: brightness,
          tagsProvider: provider,
          selectedTagIds: selectedIds,
        ),
      );
      await tester.pumpAndSettle();

      final surface = ColorsUI.getSurface(brightness);
      for (final tag in tags) {
        final isSelected = selectedIds.contains(tag.uuid);
        final tagColor = Color(TagColorUtil.hexToInt(tag.color));
        final expectedBg = Color.alphaBlend(
          tagColor.withValues(alpha: isSelected ? 0.85 : 0.12),
          surface,
        );
        final expectedFg = ColorsUI.getAccessibleTextColor(expectedBg);

        final chipFinder = find
            .ancestor(
              of: find.text(tag.name),
              matching: find.byType(AnimatedContainer),
            )
            .first;
        final chip = tester.widget<AnimatedContainer>(chipFinder);
        final deco = _asBoxDecoration(chip.decoration);
        expect(deco.color, expectedBg, reason: '${tag.name} $brightness');
        expect(deco.color!.a, 1.0, reason: '${tag.name} $brightness opaque');
        expect(
          ColorsUI.contrastRatio(expectedFg, expectedBg),
          greaterThanOrEqualTo(ColorsUI.minContrastRatio),
          reason: '${tag.name} $brightness',
        );

        // Ο δυναμικός border ανά tag μένει.
        final border = deco.border! as Border;
        expect(
          border.top.color,
          isSelected ? tagColor : tagColor.withValues(alpha: 0.5),
        );

        final text = tester.widget<Text>(find.text(tag.name));
        expect(text.style?.color, expectedFg, reason: '${tag.name} $brightness');
        expect(text.style?.fontWeight, isSelected ? FontWeight.w700 : FontWeight.w500);

        if (isSelected) {
          final check = tester.widget<Icon>(
            find.descendant(
              of: chipFinder,
              matching: find.byIcon(Icons.check_rounded),
            ),
          );
          expect(check.color, expectedFg);
        }
      }
    }
  });

  testWidgets('E147: palette check/ring + preview light/dark', (tester) async {
    final colored = Color(
      TagColorUtil.hexToInt(TagColorUtil.defaultColors[2]), // κόκκινο #C62828
    );

    for (final brightness in Brightness.values) {
      final provider = _FakeTagsProvider(const <TagModel>[]);
      addTearDown(provider.dispose);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        _host(
          brightness: brightness,
          tagsProvider: provider,
          selectedTagIds: const <String>[],
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Νέο tag'));
      await tester.pumpAndSettle();

      final dialog = find.byType(AlertDialog);
      expect(dialog, findsOneWidget);
      final surface = ColorsUI.getSurface(brightness);
      final ringColor = ColorsUI.getAccessibleTextColor(surface);

      void expectChosen(Color chosen) {
        final check = tester.widget<Icon>(
          find.descendant(
            of: dialog,
            matching: find.byIcon(Icons.check_rounded),
          ),
        );
        expect(check.color, ColorsUI.getAccessibleTextColor(chosen));
        expect(
          ColorsUI.contrastRatio(check.color!, chosen),
          greaterThanOrEqualTo(ColorsUI.minContrastRatio),
        );

        final ringed = tester
            .widgetList<AnimatedContainer>(
              find.descendant(
                of: dialog,
                matching: find.byType(AnimatedContainer),
              ),
            )
            .where((c) {
              final d = c.decoration;
              if (d is! BoxDecoration) return false;
              final b = d.border;
              return b is Border && b.top.color != Colors.transparent;
            })
            .toList();
        expect(ringed, hasLength(1));
        final ringBorder =
            _asBoxDecoration(ringed.single.decoration).border! as Border;
        expect(ringBorder.top.color, ringColor);
        expect(
          ColorsUI.contrastRatio(ringBorder.top.color, surface),
          greaterThanOrEqualTo(3.0),
        );

        final previewText = find.descendant(
          of: dialog,
          matching: find.text('Νέο tag'),
        );
        expect(previewText, findsOneWidget);
        final previewBg = Color.alphaBlend(
          chosen.withValues(alpha: 0.15),
          surface,
        );
        final previewBox = tester
            .widgetList<Container>(
              find.ancestor(of: previewText, matching: find.byType(Container)),
            )
            .firstWhere((c) {
              final d = c.decoration;
              return d is BoxDecoration && d.border != null;
            });
        final previewDeco = previewBox.decoration! as BoxDecoration;
        expect(previewDeco.color, previewBg);
        expect(previewDeco.color!.a, 1.0);
        final previewStyle = tester.widget<Text>(previewText).style!;
        expect(previewStyle.color, ColorsUI.getAccessibleTextColor(previewBg));
        expect(
          ColorsUI.contrastRatio(previewStyle.color!, previewBg),
          greaterThanOrEqualTo(ColorsUI.minContrastRatio),
        );
      }

      // Προεπιλογή: πρώτο default χρώμα.
      expectChosen(
        Color(TagColorUtil.hexToInt(TagColorUtil.defaultColors.first)),
      );

      // Αλλαγή σε κόκκινο swatch → νέο ring/check/preview.
      final redSwatch = find.descendant(
        of: dialog,
        matching: find.byWidgetPredicate(
          (w) =>
              w is AnimatedContainer &&
              w.decoration is BoxDecoration &&
              (w.decoration! as BoxDecoration).color == colored,
        ),
      );
      expect(redSwatch, findsOneWidget);
      await tester.ensureVisible(redSwatch);
      await tester.tap(redSwatch);
      await tester.pumpAndSettle();

      expectChosen(colored);
    }
  });

  testWidgets('E170: διπλό όνομα tag → ο διάλογος μένει ανοιχτός με inline μήνυμα', (
    tester,
  ) async {
    final provider = _DuplicateTagProvider(<TagModel>[
      _tag('t1', 'Καφές', '#2196F3'),
    ]);
    addTearDown(provider.dispose);

    await tester.pumpWidget(
      _host(
        brightness: Brightness.light,
        tagsProvider: provider,
        selectedTagIds: const <String>[],
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Νέο tag'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Καφές');
    await tester.tap(find.text('Δημιουργία'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Το tag "Καφές" υπάρχει ήδη'), findsOneWidget);
    expect(provider.clearErrorCalls, 1);
    await tester.pump(const Duration(milliseconds: 200));
  });
}
