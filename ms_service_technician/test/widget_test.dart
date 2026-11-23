import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ms_service_technician/app/app.dart';

void main() {
  testWidgets('MS Technician App renders Field Engineer Login and navigates to Dashboard', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const ProviderScope(
        child: MSTechnicianApp(),
      ),
    );

    await tester.pumpAndSettle();

    // Verify Technician branding is present
    expect(find.text('MS Service Technician'), findsOneWidget);
    expect(find.text('Field Engineer Mobile Portal'), findsOneWidget);
    expect(find.text('Field Engineer Login'), findsOneWidget);
    expect(find.text('Technician ID / Mobile Number'), findsOneWidget);
    expect(find.text('Sign In to Duty Portal'), findsOneWidget);
    expect(find.text('One-Tap Demo Technician Sign-In'), findsOneWidget);

    // Verify Admin and Customer roles DO NOT exist
    expect(find.text('Admin Portal'), findsNothing);
    expect(find.text('Customer Portal'), findsNothing);
    expect(find.text('Login as Admin'), findsNothing);
    expect(find.text('Login as Customer'), findsNothing);

    // Tap One-Tap Demo Technician Sign-In
    final demoBtn = find.text('One-Tap Demo Technician Sign-In');
    await tester.ensureVisible(demoBtn);
    await tester.pumpAndSettle();
    await tester.tap(demoBtn);
    await tester.pumpAndSettle();

    // Verify Technician Dashboard renders
    expect(find.text('Suresh Kumar'), findsWidgets);
    expect(find.text('Assigned Jobs'), findsOneWidget);
    expect(find.text('In Progress'), findsWidgets);
    expect(find.text('Completed'), findsWidgets);
    expect(find.text('Est. Earnings'), findsOneWidget);

    // Verify Bottom Navigation items
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('My Jobs'), findsOneWidget);
    expect(find.text('Attendance'), findsOneWidget);
    expect(find.text('Earnings'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
  });
}
