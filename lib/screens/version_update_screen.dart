import 'package:flutter/material.dart';
import 'package:birthday_calendar/theme/app_theme.dart';

class VersionUpdateScreen extends StatelessWidget {
  const VersionUpdateScreen({
    required this.currentVersion,
    required this.latestVersion,
    super.key,
  });

  final String currentVersion;
  final String latestVersion;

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
                  Icons.system_update_alt,
                  size: 72,
                  color: AppTheme.primaryColor,
                ),
                const SizedBox(height: 24),
                Text(
                  'Hay una nueva versión disponible',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Text(
                  'Por favor, descarga la nueva versión para poder usar la '
                  'aplicación.\n\n'
                  'Versión instalada: $currentVersion\n'
                  'Última versión: $latestVersion',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
