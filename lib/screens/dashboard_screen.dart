import 'package:flutter/material.dart';
import 'package:birthday_calendar/services/firestore_services.dart';
import 'package:birthday_calendar/services/authentication_services.dart';
import 'package:birthday_calendar/theme/app_theme.dart';
import 'package:birthday_calendar/services/notification_services.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  // Servicios
  final authService = AuthService();
  final firestoreService = FirestoreService();
  final notificationService = NotificationService();

  // Future guardado para poder refrescar manualmente
  late Future<List> birthdaysFuture;
  final TextEditingController searchController = TextEditingController();
  String searchQuery = '';

  @override
  void initState() {
    super.initState();

    // Registrar la última visita del usuario
    _updateLastVisit();

    // Cargamos los cumpleaños una sola vez al iniciar la pantalla
    birthdaysFuture = firestoreService.getBirthdays();

    // Inicializar y pedir permisos de notificaciones al arrancar
    _setupNotifications();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  // Las fechas se guardan como dd-mm; se unifican los separadores para aceptar
  // tanto dd-mm como dd/mm en la búsqueda.
  bool _matchesSearch(dynamic birthday) {
    final query = searchQuery.trim().toLowerCase().replaceAll('-', '/');
    if (query.isEmpty) return true;

    final name = birthday['nombre'].toString().toLowerCase();
    final date = birthday['cumpleaños']
        .toString()
        .replaceAll('-', '/')
        .toLowerCase();
    return name.contains(query) || date.contains(query);
  }

  Future<void> _updateLastVisit() async {
    try {
      await firestoreService.updateLastVisit();
    } catch (e) {
      // Ignorar errores de red para no interrumpir el flujo del usuario
    }
  }

  Future<void> _setupNotifications() async {
    try {
      await notificationService.requestPermissions();
      // Reutiliza la misma lectura que alimenta la lista del dashboard.
      final birthdays = await birthdaysFuture;
      final count = await notificationService.scheduleBirthdayNotifications(
        birthdays,
      );
      if (mounted) {
        _showSnackBar(
          '🔔 Se han programado $count notificaciones de cumpleaños',
        );
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar(
          '⚠️ Error al programar notificaciones: $e',
          isError: true,
        );
      }
    }
  }

  /// Refresca los datos desde Firestore y reprograma las notificaciones locales
  void refreshBirthdays() {
    final refreshedBirthdays = firestoreService.getBirthdays();
    setState(() {
      birthdaysFuture = refreshedBirthdays;
    });
    _rescheduleNotifications(refreshedBirthdays);
  }

  Future<void> _rescheduleNotifications(Future<List> birthdaysLoad) async {
    try {
      final birthdays = await birthdaysLoad;
      final count = await notificationService.scheduleBirthdayNotifications(
        birthdays,
      );
      if (mounted) {
        _showSnackBar('🔔 Se han actualizado $count notificaciones');
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar(
          '⚠️ Error al reprogramar notificaciones: $e',
          isError: true,
        );
      }
    }
  }

  /// Muestra un SnackBar informativo
  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // APP BAR PRINCIPAL
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text(
          'Mis cumpleaños',
          style: TextStyle(
            color: AppTheme.backgroundColor,
            fontWeight: FontWeight.bold,
          ),
        ),

        // Botones de acción
        actions: [
          //boton para cerrar sesion y borrar notificaciones
          IconButton(
            icon: const Icon(Icons.logout, color: AppTheme.backgroundColor),
            tooltip: 'Cerrar sesión',
            onPressed: () async {
              // Limpiar todas las notificaciones al cerrar sesión para evitar fugas de datos
              await notificationService.cancelAllNotifications();
              await authService.signOut();

              if (context.mounted) {
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  'home',
                  (route) => false,
                );
              }
            },
          ),
        ],
      ),

      // CUERPO PRINCIPAL
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 8),
                child: TextField(
                  controller: searchController,
                  onChanged: (value) => setState(() => searchQuery = value),
                  decoration: InputDecoration(
                    hintText: 'Buscar por nombre o fecha (dd/mm)',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: searchQuery.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Limpiar búsqueda',
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              searchController.clear();
                              setState(() => searchQuery = '');
                            },
                          ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              Expanded(
                // FUTURE BUILDER: carga datos de Firestore
                child: FutureBuilder(
                  future: birthdaysFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (snapshot.hasError) {
                      return Center(child: Text('Error: ${snapshot.error}'));
                    }

                    final birthdays = snapshot.data ?? [];
                    if (birthdays.isEmpty) {
                      return const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.cake_rounded,
                              size: 72,
                              color: AppTheme.primaryColor,
                            ),
                            SizedBox(height: 16),
                            Text(
                              'No tienes cumpleaños registrados',
                              style: TextStyle(
                                fontSize: 16,
                                color: AppTheme.primaryColor,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Pulsa el botón + para registar un cumpleaños!',
                              style: TextStyle(
                                fontSize: 13,
                                color: AppTheme.primaryColor,
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    // El filtro se aplica en memoria sobre la lista ya cargada.
                    final filteredBirthdays = birthdays
                        .where(_matchesSearch)
                        .toList();
                    if (filteredBirthdays.isEmpty) {
                      return const Center(
                        child: Text('No se encontraron cumpleaños'),
                      );
                    }

                    return ListView.builder(
                      itemCount: filteredBirthdays.length,
                      itemBuilder: (context, index) {
                        final birthday = filteredBirthdays[index];

                        return GestureDetector(
                          onTap: () async {
                            await Navigator.pushNamed(
                              context,
                              'edit',
                              arguments: birthday,
                            );
                            refreshBirthdays();
                          },
                          child: Card(
                            elevation: 10,
                            margin: const EdgeInsets.only(
                              bottom: 10,
                              right: 20,
                              left: 20,
                              top: 10,
                            ),
                            child: ListTile(
                              title: Text(birthday['nombre']),
                              subtitle: Text(birthday['cumpleaños'].toString()),
                              trailing: const Icon(Icons.edit),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),

      // BOTÓN (crear cumpleaños)
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          // Espera a que vuelva de crear
          await Navigator.pushNamed(context, 'insert');

          // refresca lista
          refreshBirthdays();
        },

        backgroundColor: AppTheme.primaryColor,
        tooltip: 'Nuevo cumpleaños',
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
