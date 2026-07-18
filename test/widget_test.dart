import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:coffee_shop_management_system/core/theme/app_theme.dart';
import 'package:coffee_shop_management_system/providers/auth_provider.dart';
import 'package:coffee_shop_management_system/screens/auth/login_screen.dart';

void main() {
  testWidgets('Login screen smoke test', (WidgetTester tester) async {
    // Set up mock SharedPreferences so AuthProvider.initialize() can complete.
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: ChangeNotifierProvider(
          create: (_) => AuthProvider()..initialize(),
          child: const LoginScreen(),
        ),
      ),
    );

    // Let the async initialize() settle
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Verify key UI elements are present
    expect(find.text('BrewMate'), findsOneWidget);
    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
  });
}
