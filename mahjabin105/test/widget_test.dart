import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mahjabin105/main.dart';


void main() {
  testWidgets('App launches and shows login page', (WidgetTester tester) async {
    await tester.pumpWidget(const SkincareApp());
    await tester.pumpAndSettle();

    // Login page should show the app title
    expect(find.text('Skincare Manager'), findsOneWidget);

    // Sign In button should be present
    expect(find.text('Sign In'), findsOneWidget);

    // Email and Password fields should be present
    expect(find.byType(TextFormField), findsNWidgets(2));
  });
}