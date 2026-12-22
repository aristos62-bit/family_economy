// ============================================================
// FILE: login_page_test.dart
// Path: test/unit/presentation/auth/login_page_test.dart
// Ρόλος: AUD-013 — μήνυμα προσγείωσης στη σελίδα σύνδεσης.
// ============================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:family_economy/core/utils/message_policy.dart';
import 'package:family_economy/presentation/auth/login_page.dart';

void main() {
  testWidgets('LoginRegisterPage εμφανίζει το initialMessage', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: LoginRegisterPage(initialMessage: MessagePolicy.sessionExpired),
      ),
    );

    expect(find.text(MessagePolicy.sessionExpired), findsOneWidget);
  });

  testWidgets('LoginRegisterPage χωρίς initialMessage δεν δείχνει μήνυμα', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: LoginRegisterPage()),
    );

    expect(find.text(MessagePolicy.sessionExpired), findsNothing);
  });
}
