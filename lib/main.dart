import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:birthday_calendar/theme/app_theme.dart';
import 'package:birthday_calendar/routes/app_routes.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';

import 'package:birthday_calendar/services/notification_services.dart';
import 'package:birthday_calendar/services/ad_service.dart';
import 'package:birthday_calendar/services/app_version_service.dart';
import 'package:birthday_calendar/screens/version_update_screen.dart';
import 'package:birthday_calendar/services/shared_birthday_invite.dart';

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
  late Future<String?> _latestAppVersion;
  final _navigatorKey = GlobalKey<NavigatorState>();
  late final AppLinks _appLinks;
  StreamSubscription<Uri>? _linkSubscription;
  String? _initialRouteName;

  @override
  void initState() {
    super.initState();
    unawaited(AdService.instance.initialize());
    _latestAppVersion = AppVersionService().getLatestVersion();
    _appLinks = AppLinks();
    _linkSubscription = _appLinks.uriLinkStream.listen(
      _handleIncomingLink,
      onError: (Object error) {
        debugPrint('No se pudo recibir el enlace compartido: $error');
      },
    );
    unawaited(_loadInitialLink());
  }

  Future<void> _loadInitialLink() async {
    try {
      final initialLink = await _appLinks.getInitialLink();
      if (initialLink != null) {
        _handleIncomingLink(initialLink);
      }
    } catch (error) {
      debugPrint('No se pudo leer el enlace inicial: $error');
    }
  }

  void _handleIncomingLink(Uri uri) {
    final invite = SharedBirthdayInvite.fromUri(uri);
    if (invite == null) return;

    SharedBirthdayInvite.pending = invite;
    final navigator = _navigatorKey.currentState;
    if (navigator == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final readyNavigator = _navigatorKey.currentState;
        final targetRoute = FirebaseAuth.instance.currentUser == null
            ? 'login'
            : 'dashboard';
        if (readyNavigator == null || _initialRouteName == targetRoute) return;
        _navigateToInvite(readyNavigator, targetRoute);
      });
      return;
    }

    final targetRoute = FirebaseAuth.instance.currentUser == null
        ? 'login'
        : 'dashboard';
    _navigateToInvite(navigator, targetRoute);
  }

  void _navigateToInvite(NavigatorState navigator, String targetRoute) {
    if (targetRoute == 'login') {
      navigator.pushNamed('login');
    } else {
      navigator.pushNamedAndRemoveUntil('dashboard', (route) => false);
    }
  }

  @override
  void dispose() {
    _linkSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: _latestAppVersion,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return MaterialApp(
            key: const ValueKey('version-checking'),
            debugShowCheckedModeBanner: false,
            title: 'Birthday Calendar',
            theme: AppTheme.lightTheme(),
            home: const _VersionCheckingScreen(),
          );
        }

        if (snapshot.hasError) {
          return MaterialApp(
            key: const ValueKey('version-check-failed'),
            debugShowCheckedModeBanner: false,
            title: 'Birthday Calendar',
            theme: AppTheme.lightTheme(),
            home: _VersionCheckFailedScreen(
              error: snapshot.error.toString(),
              onRetry: _retryVersionCheck,
            ),
          );
        }

        final latestVersion = snapshot.data;
        if (latestVersion != null &&
            latestVersion != AppVersionService.currentVersion) {
          return MaterialApp(
            key: const ValueKey('version-update-required'),
            debugShowCheckedModeBanner: false,
            title: 'Birthday Calendar',
            theme: AppTheme.lightTheme(),
            home: VersionUpdateScreen(
              currentVersion: AppVersionService.currentVersion,
              latestVersion: latestVersion,
            ),
          );
        }

        final user = FirebaseAuth.instance.currentUser;
        final initialRoute = user != null
            ? 'dashboard'
            : SharedBirthdayInvite.pending != null
            ? 'login'
            : AppRoutes.initialRoute;
        _initialRouteName = initialRoute;
        return MaterialApp(
          key: const ValueKey('birthday-calendar'),
          debugShowCheckedModeBanner: false,
          title: 'Bithday-Calendar',
          theme: AppTheme.lightTheme(),
          navigatorKey: _navigatorKey,
          routes: AppRoutes.routes,
          initialRoute: initialRoute,
        );
      },
    );
  }

  void _retryVersionCheck() {
    setState(() {
      _latestAppVersion = AppVersionService().getLatestVersion();
    });
  }
}

class _VersionCheckingScreen extends StatelessWidget {
  const _VersionCheckingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Comprobando la versión...'),
          ],
        ),
      ),
    );
  }
}

class _VersionCheckFailedScreen extends StatelessWidget {
  const _VersionCheckFailedScreen({required this.error, required this.onRetry});

  final String error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.cloud_off,
                  size: 64,
                  color: AppTheme.primaryColor,
                ),
                const SizedBox(height: 20),
                Text(
                  'No se pudo comprobar la versión',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Comprueba tu conexión e inténtalo de nuevo para poder '
                  'usar la aplicación.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  error,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: onRetry,
                  child: const Text('Reintentar'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
