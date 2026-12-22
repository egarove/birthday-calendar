import 'package:flutter/material.dart';
import 'package:birthday_calendar/screens/screens.dart';

class AppRoutes {
  static const initialRoute = 'home';

  static Map<String, Widget Function(BuildContext)> routes = {
    'home': (BuildContext context) => const HomeScreen(),
    'login': (BuildContext context) => const LoginScreen(),
    'register': (BuildContext context) => const RegisterScreen(),
    'dashboard': (BuildContext context) => const DashboardScreen(),
    'settings': (BuildContext context) => const SettingsScreen(),
    'edit': (BuildContext context) => const EditScreen(),
    'insert': (BuildContext context) => const InsertScreen(),
    'privacy-policy': (BuildContext context) =>
        const LegalDocumentScreen(document: LegalDocument.privacy),
    'terms': (BuildContext context) =>
        const LegalDocumentScreen(document: LegalDocument.terms),
    'tracking-policy': (BuildContext context) =>
        const LegalDocumentScreen(document: LegalDocument.tracking),
  };
}
