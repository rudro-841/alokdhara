import 'package:alokdhara/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('welcome screen displays Alokdhara content', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const AlokdharaApp());

    expect(find.text('আলোকধারা'), findsOneWidget);
    expect(find.text('ALOKDHARA'), findsOneWidget);
    expect(find.text('You are not alone'), findsOneWidget);
    expect(find.text('Log In'), findsOneWidget);
    expect(find.text('Sign Up'), findsOneWidget);
  });
}
