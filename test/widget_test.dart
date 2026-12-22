import 'package:flutter_test/flutter_test.dart';
import 'package:m3ak/main.dart';

void main() {
  testWidgets('App basic smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const Ma3akApp());
    expect(find.text('سند'), findsWidgets);
    await tester.pump(const Duration(seconds: 3));
  });
}
