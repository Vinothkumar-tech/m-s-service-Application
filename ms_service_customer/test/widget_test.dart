import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ms_service_customer/app/app.dart';

void main() {
  testWidgets('CustomerApp smoke test and navigation verify', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(
        child: CustomerApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Verify Home Screen elements
    expect(find.textContaining('Rajesh Sharma'), findsWidgets);
    expect(find.text('Book Appliance Service'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Book'), findsOneWidget);
    expect(find.text('My Orders'), findsOneWidget);
    expect(find.text('Bills'), findsOneWidget);
    expect(find.text('Account'), findsOneWidget);

    // Switch to 'Book' tab
    await tester.tap(find.text('Book'));
    await tester.pumpAndSettle();
    expect(find.text('Book a Service'), findsOneWidget);
    expect(find.text('1. CHOOSE APPLIANCE'), findsOneWidget);

    // Switch to 'My Orders' tab
    await tester.tap(find.text('My Orders'));
    await tester.pumpAndSettle();
    expect(find.text('My Service Requests'), findsOneWidget);

    // Switch to 'Bills' tab
    await tester.tap(find.text('Bills'));
    await tester.pumpAndSettle();
    expect(find.text('Bills & Payments'), findsOneWidget);

    // Switch to 'Account' tab
    await tester.tap(find.text('Account'));
    await tester.pumpAndSettle();
    expect(find.text('My Account'), findsOneWidget);
    expect(find.text('Saved Addresses'), findsOneWidget);
  });
}
