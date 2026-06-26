import 'package:flutter_test/flutter_test.dart';

import 'package:coffee_shop_management_system/app.dart';

void main() {
  testWidgets('Login screen smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const BrewMateApp());
    await tester.pumpAndSettle();

    expect(find.text('BrewMate'), findsOneWidget);
    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
  });
}
