// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:grabba_app/main.dart';
import 'package:grabba_app/providers/auth_provider.dart';
import 'package:grabba_app/providers/cart_provider.dart';
import 'package:grabba_app/screens/login.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('Grabba app builds without crashing', (WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthProvider()),
          ChangeNotifierProvider(create: (_) => CartProvider()),
        ],
        child: Grabba(),
      ),
    );

    // Trigger a frame
    await tester.pump();

    // Verify some widget exists
    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.byType(LoginScreen), findsOneWidget);
  });
}
