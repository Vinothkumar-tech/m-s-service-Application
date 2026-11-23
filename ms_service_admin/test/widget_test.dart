import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ms_service_admin/app/app.dart';

void main() {
  const mobileScreenSizes = <String, Size>{
    'Small Mobile (320px width - e.g. Compact / Entry Android)': Size(320, 640),
    'Standard Mobile (360px width - e.g. Vivo / Oppo / Redmi)': Size(360, 800),
    'Modern Mobile (390px width - e.g. iPhone 14/15/16)': Size(390, 844),
    'Large Mobile (412px width - e.g. Pixel / Galaxy S24)': Size(412, 915),
  };

  for (final entry in mobileScreenSizes.entries) {
    testWidgets('MS Admin App renders error-free on ${entry.key}', (WidgetTester tester) async {
      tester.view.physicalSize = Size(entry.value.width * 2.0, entry.value.height * 2.0);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const ProviderScope(
          child: MSAdminApp(),
        ),
      );

      // Initial frame
      await tester.pumpAndSettle();

      // Verify Admin branding is visible and properly rendered
      expect(find.text('MS Service Admin'), findsOneWidget);
      expect(find.text('Admin Portal'), findsOneWidget);
      expect(find.text('Admin ID / Email'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Sign In as Administrator'), findsOneWidget);
      expect(find.text('One-Tap Demo Admin Sign-In'), findsOneWidget);

      // Verify role selection tabs for Technician & Customer DO NOT exist in Admin app
      expect(find.text('Technician Portal'), findsNothing);
      expect(find.text('Customer Portal'), findsNothing);
      expect(find.text('Login as Technician'), findsNothing);
      expect(find.text('Login as Customer'), findsNothing);

      // Tap One-Tap Demo Admin Sign-In
      final demoBtn = find.text('One-Tap Demo Admin Sign-In');
      await tester.ensureVisible(demoBtn);
      await tester.pumpAndSettle();
      await tester.tap(demoBtn);
      await tester.pumpAndSettle();

      // Verify Dashboard is navigated to without any overflow
      expect(find.text('Dashboard'), findsWidgets);
      expect(find.text('Operational Overview'), findsOneWidget);
      expect(find.text('Customers'), findsWidgets);
      expect(find.text('Technicians'), findsWidgets);

      // Switch tabs in Shell Layout on this screen size to ensure zero layout errors
      final servicesTab = find.text('Services');
      if (servicesTab.evaluate().isNotEmpty) {
        await tester.tap(servicesTab.first);
        await tester.pumpAndSettle();
      }

      final customersTab = find.text('Customers');
      if (customersTab.evaluate().isNotEmpty) {
        await tester.tap(customersTab.first);
        await tester.pumpAndSettle();
      }

      final techniciansTab = find.text('Technicians');
      if (techniciansTab.evaluate().isNotEmpty) {
        await tester.tap(techniciansTab.first);
        await tester.pumpAndSettle();
      }

      final moreTab = find.text('More');
      if (moreTab.evaluate().isNotEmpty) {
        await tester.tap(moreTab.first);
        await tester.pumpAndSettle();
      }
    });
  }
}
