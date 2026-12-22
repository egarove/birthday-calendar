import 'package:firebase_auth/firebase_auth.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:flutter/material.dart';
import 'package:birthday_calendar/services/authentication_services.dart';
import 'package:birthday_calendar/services/firestore_services.dart';
import 'package:birthday_calendar/services/notification_services.dart';
import 'package:birthday_calendar/services/shared_birthday_invite.dart';
import 'package:birthday_calendar/theme/app_theme.dart';
import 'package:url_launcher/url_launcher.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _authService = AuthService();
  final _firestoreService = FirestoreService();
  final _notificationService = NotificationService();
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _shareNameController = TextEditingController();
  final _birthdayController = TextEditingController();
  final _preferenceController = TextEditingController();
  final List<String> _preferences = [];

  DateTime? _birthday;
  bool _isLoading = true;
  bool _isSaving = false;
  bool _isSendingReset = false;
  bool _isSharingBirthday = false;
  bool _isSigningOut = false;
  bool _isDeletingAccount = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _shareNameController.dispose();
    _birthdayController.dispose();
    _preferenceController.dispose();
    super.dispose();
  }

  DateTime? _parseBirthday(dynamic value) {
    if (value is! String) return null;
    final parts = value.split('-');
    if (parts.length != 3) return null;

    final day = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final year = int.tryParse(parts[2]);
    if (day == null || month == null || year == null) return null;

    try {
      final date = DateTime(year, month, day);
      if (date.year != year || date.month != month || date.day != day) {
        return null;
      }
      return date;
    } on ArgumentError {
      return null;
    }
  }

  Future<void> _loadProfile() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });

    try {
      final profile = await _authService.getCurrentUserProfile();
      if (!mounted) return;

      final user = _authService.currentUser;
      _emailController.text =
          (profile['email'] as String?) ?? user?.email ?? '';
      _shareNameController.text =
          (profile['displayName'] as String?) ?? user?.displayName ?? '';
      _birthday = _parseBirthday(profile['birthday'] ?? profile['cumpleaños']);
      _birthdayController.text = _birthday == null
          ? ''
          : _formattedBirthday(_birthday!);
      _preferences
        ..clear()
        ..addAll(
          (profile['gustos'] as List<dynamic>? ?? const []).whereType<String>(),
        );
      setState(() => _isLoading = false);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = error.toString();
      });
    }
  }

  Future<void> _selectBirthday() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: _birthday ?? DateTime(now.year - 20, 1, 1),
      firstDate: DateTime(1900),
      lastDate: now,
      helpText: 'Selecciona tu cumpleaños',
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
    );

    if (selected != null && mounted) {
      setState(() {
        _birthday = selected;
        _birthdayController.text = _formattedBirthday(selected);
      });
    }
  }

  void _addPreference() {
    final preference = _preferenceController.text.trim();
    if (preference.isEmpty) return;

    setState(() {
      if (!_preferences.any(
        (item) => item.toLowerCase() == preference.toLowerCase(),
      )) {
        _preferences.add(preference);
      }
      _preferenceController.clear();
    });
  }

  List<String> _preferencesToSave() {
    final preferences = List<String>.from(_preferences);
    final pendingPreference = _preferenceController.text.trim();
    if (pendingPreference.isNotEmpty &&
        !preferences.any(
          (item) => item.toLowerCase() == pendingPreference.toLowerCase(),
        )) {
      preferences.add(pendingPreference);
    }
    return preferences;
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    setState(() => _isSaving = true);
    try {
      final emailChangePending = await _authService.updateProfile(
        email: _emailController.text,
        displayName: _shareNameController.text,
        birthday: _birthday,
        preferences: _preferencesToSave(),
      );
      if (!mounted) return;
      setState(() => _isSaving = false);
      _showMessage(
        emailChangePending
            ? 'Datos guardados. Confirma el cambio de correo desde tu bandeja de entrada'
            : 'Tus datos se han actualizado',
      );
      Navigator.pop(context);
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      _showMessage(
        error.message ?? 'No se pudieron actualizar tus datos',
        isError: true,
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      _showMessage(
        'No se pudieron actualizar tus datos: $error',
        isError: true,
      );
    }
  }

  Future<void> _sendPasswordReset() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      _showMessage('Añade un correo electrónico válido primero', isError: true);
      return;
    }

    setState(() => _isSendingReset = true);
    try {
      await _authService.sendPasswordResetEmail(email);
      if (!mounted) return;
      setState(() => _isSendingReset = false);
      _showMessage('Te hemos enviado un correo para cambiar la contraseña');
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      setState(() => _isSendingReset = false);
      _showMessage(
        error.message ?? 'No se pudo enviar el correo',
        isError: true,
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSendingReset = false);
      _showMessage('No se pudo enviar el correo: $error', isError: true);
    }
  }

  Future<void> _shareBirthdayOnWhatsApp() async {
    final birthday = _birthday;
    if (birthday == null) {
      _showMessage(
        'Añade tu fecha de cumpleaños antes de compartirla',
        isError: true,
      );
      return;
    }
    final name = _shareNameController.text.trim();
    if (name.isEmpty) {
      _showMessage(
        'Añade tu nombre antes de compartir tu cumpleaños',
        isError: true,
      );
      return;
    }
    if (name.length > 100 || name.contains('/')) {
      _showMessage(
        'El nombre debe tener 100 caracteres o menos y no incluir /',
        isError: true,
      );
      return;
    }

    final date =
        '${birthday.day.toString().padLeft(2, '0')}/'
        '${birthday.month.toString().padLeft(2, '0')}';
    final inviteDate =
        '${birthday.day.toString().padLeft(2, '0')}-'
        '${birthday.month.toString().padLeft(2, '0')}';
    final inviteLink = SharedBirthdayInvite.createLink(
      name: name,
      date: inviteDate,
    );
    final message =
        '¡Añádeme a tus cumpleaños! Pulsa este enlace para añadir a $name '
        '($date): $inviteLink';
    final whatsappUri = Uri.https('wa.me', '/', {'text': message});

    setState(() => _isSharingBirthday = true);
    try {
      final opened = await launchUrl(
        whatsappUri,
        mode: LaunchMode.externalApplication,
      );
      if (!mounted) return;
      if (!opened) {
        _showMessage('No se pudo abrir WhatsApp', isError: true);
      }
    } catch (error) {
      if (!mounted) return;
      _showMessage('No se pudo abrir WhatsApp: $error', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isSharingBirthday = false);
      }
    }
  }

  Future<void> _signOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cerrar sesión'),
        content: const Text('¿Quieres cerrar la sesión de tu cuenta?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isSigningOut = true);
    try {
      await _notificationService.cancelAllNotifications();
      await _authService.signOut();
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, 'home', (route) => false);
    } catch (error) {
      if (!mounted) return;
      setState(() => _isSigningOut = false);
      _showMessage('No se pudo cerrar la sesión: $error', isError: true);
    }
  }

  Future<void> _deleteAccount() async {
    final firstConfirmation = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar cuenta'),
        content: const Text(
          'Se eliminarán tu cuenta y todos tus datos, incluidos los '
          'cumpleaños guardados. Esta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppTheme.errorColor),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Continuar'),
          ),
        ],
      ),
    );
    if (firstConfirmation != true || !mounted) return;

    final confirmationController = TextEditingController();
    final passwordController = TextEditingController();
    final requiresPassword = _authService.currentUserUsesPassword;
    final secondConfirmation = await showDialog<bool>(
      context: context,
      builder: (context) {
        String? confirmationError;
        String? passwordError;
        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('Confirma la eliminación'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Escribe ELIMINAR para borrar definitivamente.'),
                  const SizedBox(height: 12),
                  TextField(
                    controller: confirmationController,
                    onChanged: (_) {
                      if (confirmationError != null) {
                        setDialogState(() => confirmationError = null);
                      }
                    },
                    decoration: InputDecoration(
                      labelText: 'Confirmación',
                      errorText: confirmationError,
                    ),
                  ),
                  if (requiresPassword) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: passwordController,
                      obscureText: true,
                      onChanged: (_) {
                        if (passwordError != null) {
                          setDialogState(() => passwordError = null);
                        }
                      },
                      decoration: InputDecoration(
                        labelText: 'Contraseña actual',
                        errorText: passwordError,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancelar'),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: AppTheme.errorColor,
                ),
                onPressed: () {
                  setDialogState(() {
                    confirmationError =
                        confirmationController.text.trim() == 'ELIMINAR'
                        ? null
                        : 'Escribe ELIMINAR para continuar';
                    passwordError =
                        requiresPassword && passwordController.text.isEmpty
                        ? 'Introduce tu contraseña'
                        : null;
                  });
                  if (confirmationError != null || passwordError != null) {
                    return;
                  }
                  Navigator.pop(context, true);
                },
                child: const Text('Eliminar cuenta'),
              ),
            ],
          ),
        );
      },
    );
    final password = passwordController.text;
    confirmationController.dispose();
    passwordController.dispose();
    if (secondConfirmation != true || !mounted) return;

    setState(() => _isDeletingAccount = true);
    try {
      await _authService.reauthenticateCurrentUser(
        password: requiresPassword ? password : null,
      );
      await _authService.signOutGoogleProvider();
      await _notificationService.cancelAllNotifications();
      await _firestoreService.deleteCurrentUserData();
      await _authService.deleteCurrentAccount();
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, 'home', (route) => false);
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      setState(() => _isDeletingAccount = false);
      _showMessage(
        error.message ?? 'No se pudo verificar o eliminar la cuenta',
        isError: true,
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _isDeletingAccount = false);
      _showMessage('No se pudo eliminar la cuenta: $error', isError: true);
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError
              ? Colors.red.shade700
              : Colors.green.shade700,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  String _formattedBirthday(DateTime birthday) =>
      '${birthday.day.toString().padLeft(2, '0')}-'
      '${birthday.month.toString().padLeft(2, '0')}-${birthday.year}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes')),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _loadError != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'No se pudieron cargar tus datos',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _loadError!,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loadProfile,
                        child: const Text('Reintentar'),
                      ),
                    ],
                  ),
                ),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Datos de la cuenta',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 14),
                        Form(
                          key: _formKey,
                          child: Column(
                            children: [
                              TextFormField(
                                controller: _shareNameController,
                                decoration: const InputDecoration(
                                  labelText: 'Nombre para compartir',
                                  helperText: 'Este nombre se guardará en el cumpleaños compartido.',
                                  prefixIcon: Icon(Icons.person_outline),
                                ),
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _emailController,
                                decoration: const InputDecoration(
                                  labelText: 'Correo electrónico',
                                  prefixIcon: Icon(Icons.email_outlined),
                                ),
                                keyboardType: TextInputType.emailAddress,
                                validator: (value) {
                                  final email = value?.trim() ?? '';
                                  if (email.isEmpty) {
                                    return 'El correo electrónico es obligatorio';
                                  }
                                  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                      .hasMatch(email)) {
                                    return 'Introduce un correo válido';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                readOnly: true,
                                onTap: _selectBirthday,
                                decoration: InputDecoration(
                                  labelText: 'Fecha de cumpleaños',
                                  hintText: 'Añadir fecha',
                                  prefixIcon: const Icon(Icons.cake_outlined),
                                  suffixIcon: IconButton(
                                    tooltip: 'Seleccionar cumpleaños',
                                    onPressed: _selectBirthday,
                                    icon: const Icon(
                                      Icons.calendar_month_outlined,
                                    ),
                                  ),
                                ),
                                controller: _birthdayController,
                              ),
                              const SizedBox(height: 20),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  'Gustos y preferencias',
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _preferenceController,
                                      decoration: const InputDecoration(
                                        labelText: 'Añadir un gusto',
                                        hintText: 'Ej.: chocolate negro',
                                      ),
                                      textInputAction: TextInputAction.done,
                                      onSubmitted: (_) => _addPreference(),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Añadir gusto',
                                    onPressed: _addPreference,
                                    icon: const Icon(Icons.add_circle_outline),
                                  ),
                                ],
                              ),
                              if (_preferences.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 10),
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: Wrap(
                                      spacing: 8,
                                      runSpacing: 4,
                                      children: _preferences
                                          .asMap()
                                          .entries
                                          .map(
                                            (entry) => InputChip(
                                              label: Text(entry.value),
                                              backgroundColor: const [
                                                AppTheme.softBlueColor,
                                                Color(0xFFFFE6A6),
                                                AppTheme.softMintColor,
                                                AppTheme.softPurpleColor,
                                              ][entry.key % 4],
                                              side: BorderSide.none,
                                              onDeleted: () => setState(
                                                () => _preferences.removeAt(
                                                  entry.key,
                                                ),
                                              ),
                                            ),
                                          )
                                          .toList(),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        ElevatedButton(
                          onPressed: _isSaving ? null : _saveProfile,
                          child: _isSaving
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('Guardar cambios'),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: _isSendingReset
                              ? null
                              : _sendPasswordReset,
                          icon: _isSendingReset
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.lock_reset_outlined),
                          label: const Text('Cambiar contraseña por correo'),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: _isSharingBirthday
                              ? null
                              : _shareBirthdayOnWhatsApp,
                          icon: _isSharingBirthday
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const FaIcon(
                                  FontAwesomeIcons.whatsapp,
                                  color: Color(0xFF25D366),
                                ),
                          label: const Text(
                            'Compartir mi cumpleaños por WhatsApp',
                          ),
                        ),
                        const SizedBox(height: 28),
                        const Divider(color: AppTheme.borderColor),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: _isSigningOut ? null : _signOut,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.errorColor,
                            side: const BorderSide(color: AppTheme.errorColor),
                          ),
                          icon: _isSigningOut
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.logout),
                          label: const Text('Cerrar sesión'),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: _isDeletingAccount ? null : _deleteAccount,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.errorColor,
                            side: const BorderSide(color: AppTheme.errorColor),
                          ),
                          icon: _isDeletingAccount
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.delete_forever_outlined),
                          label: const Text('Eliminar cuenta'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
