import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app/app.dart';
import 'core/services/push_notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase and Push Notification Service
  await PushNotificationService.initialize();

  runApp(
    const ProviderScope(
      child: MSTechnicianApp(),
    ),
  );
}
