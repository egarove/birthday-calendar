import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:birthday_calendar/theme/app_theme.dart';
import 'package:birthday_calendar/routes/app_routes.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';

import 'package:birthday_calendar/services/notification_services.dart';
import 'package:birthday_calendar/services/ad_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await NotificationService().initialize();
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    super.initState();
    unawaited(AdService.instance.initialize());
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser; //usuario actual
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Bithday-Calendar',
      theme: AppTheme.lightTheme(),
      routes: AppRoutes.routes,
      initialRoute: user != null ? 'dashboard' : AppRoutes.initialRoute,
    );
  }
}
