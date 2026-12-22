import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:birthday_calendar/theme/app_theme.dart';
import 'package:birthday_calendar/widgets/celebration_button.dart';
import 'package:birthday_calendar/widgets/celebration_header.dart';
import 'package:flutter/material.dart';
import 'package:birthday_calendar/services/authentication_services.dart';
import 'package:firebase_auth/firebase_auth.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  // Variables para el estado visual
  bool _viewPass = true;
  bool _terminos = false;
  bool _isLoadingEmail = false;
  bool _isLoadingGoogle = false;
  String? _errorTerminos;
  String? _errorGeneral;
  String? _errorBirthday;
  DateTime? _birthday;
  final TextEditingController _birthdayController = TextEditingController();
  final TextEditingController _preferenceController = TextEditingController();
  final List<String> _preferences = [];

  // para usar auth
  final authService = AuthService();

  // datos del formulario
  final TextEditingController _email = TextEditingController();

  //para que la contraseña no se borre cuando cambie la visibilidad
  final TextEditingController _passwordController = TextEditingController();

  //variable para comprobar los validator
  final myFormKey = GlobalKey<FormState>();

  //para liberar memoria
  @override
  void dispose() {
    _email.dispose();
    _passwordController.dispose();
    _birthdayController.dispose();
    _preferenceController.dispose();
    super.dispose();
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

  List<String> _getPreferences() {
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

    if (selected != null) {
      setState(() {
        _birthday = selected;
        _birthdayController.text =
            '${selected.day.toString().padLeft(2, '0')}-${selected.month.toString().padLeft(2, '0')}-${selected.year}';
        _errorBirthday = null;
      });
    }
  }

  bool _hasBirthday() {
    if (_birthday == null) {
      setState(() => _errorBirthday = 'Debes indicar tu cumpleaños');
      return false;
    }
    return true;
  }

  Widget _buildLegalDocumentLink({
    required IconData icon,
    required String title,
    required String route,
  }) {
    return ListTile(
      dense: true,
      visualDensity: VisualDensity.compact,
      leading: Icon(icon, size: 20, color: AppTheme.primaryColor),
      title: Text(title, style: const TextStyle(fontSize: 14)),
      trailing: const Icon(Icons.chevron_right, size: 20),
      onTap: () => Navigator.pushNamed(context, route),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const CelebrationBunting(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircularBackButton(
                          onPressed: () => Navigator.pop(context),
                        ),
                        const SizedBox(height: 18),
                        const Text(
                          'Crear cuenta',
                          style: TextStyle(
                            color: AppTheme.textColor,
                            fontSize: 27,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Tu cumpleaños se guardará en tu cuenta',
                          style: TextStyle(
                            color: AppTheme.mutedTextColor,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 22),
                        Form(
                          key: myFormKey,
                          child: Column(
                            children: [
                              TextFormField(
                                controller: _email,
                                decoration: const InputDecoration(
                                  labelText: 'Correo electrónico',
                                  hintText: 'tu@correo.com',
                                ),
                                keyboardType: TextInputType.emailAddress,
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Introduzca un email';
                                  }
                                  return RegExp(
                                        r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
                                      ).hasMatch(value)
                                      ? null
                                      : 'Correo incorrecto';
                                },
                              ),
                              const SizedBox(height: 16),
                              TextFormField(
                                controller: _passwordController,
                                decoration: InputDecoration(
                                  labelText: 'Contraseña',
                                  hintText: 'Mínimo 6 caracteres',
                                  suffixIcon: IconButton(
                                    onPressed: () =>
                                        setState(() => _viewPass = !_viewPass),
                                    icon: Icon(
                                      _viewPass
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined,
                                    ),
                                  ),
                                ),
                                obscureText: _viewPass,
                                validator: (value) =>
                                    (value == null || value.length < 6)
                                    ? 'Mínimo 6 caracteres'
                                    : null,
                              ),
                              const SizedBox(height: 16),
                              TextFormField(
                                controller: _birthdayController,
                                readOnly: true,
                                decoration: InputDecoration(
                                  labelText: 'Fecha de cumpleaños',
                                  hintText: 'dd-mm-aaaa',
                                  suffixIcon: IconButton(
                                    tooltip: 'Seleccionar cumpleaños',
                                    onPressed: _selectBirthday,
                                    icon: const Icon(
                                      Icons.calendar_month_outlined,
                                    ),
                                  ),
                                  errorText: _errorBirthday,
                                ),
                                onTap: _selectBirthday,
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Debes indicar tu cumpleaños';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 20),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  'Gustos y preferencias',
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(
                                        color: AppTheme.textColor,
                                        fontWeight: FontWeight.w700,
                                      ),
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
                                    icon: const Icon(Icons.add_circle_outline),
                                    onPressed: _addPreference,
                                  ),
                                ],
                              ),
                              if (_preferences.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 10),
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
                                            onDeleted: () {
                                              setState(() {
                                                _preferences.removeAt(
                                                  entry.key,
                                                );
                                              });
                                            },
                                          ),
                                        )
                                        .toList(),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        const Row(
                          children: [
                            Expanded(
                              child: Divider(color: AppTheme.borderColor),
                            ),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 10),
                              child: Text(
                                'O continúa con',
                                style: TextStyle(
                                  color: AppTheme.mutedTextColor,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Divider(color: AppTheme.borderColor),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppTheme.textColor,
                              backgroundColor: Colors.white,
                              side: const BorderSide(
                                color: AppTheme.borderColor,
                              ),
                              shape: const StadiumBorder(),
                            ),
                            onPressed: () async {
                              if (_isLoadingGoogle) return;

                              if (!_hasBirthday()) return;

                              if (!_terminos) {
                                setState(
                                  () => _errorTerminos =
                                      'Debes aceptar los términos',
                                );
                                return;
                              }

                              setState(() {
                                _isLoadingGoogle = true;
                                _errorGeneral = null;
                              });

                              try {
                                final user = await authService.signInWithGoogle(
                                  _birthdayController.text,
                                  _getPreferences(),
                                );
                                if (user != null && context.mounted) {
                                  Navigator.pushNamedAndRemoveUntil(
                                    context,
                                    'dashboard',
                                    (route) => false,
                                  );
                                }
                              } catch (e) {
                                if (!mounted) return;
                                setState(() {
                                  _errorGeneral = e.toString();
                                });
                              } finally {
                                if (mounted) {
                                  setState(() => _isLoadingGoogle = false);
                                }
                              }
                            },
                            icon: _isLoadingGoogle
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : FaIcon(
                                    FontAwesomeIcons.google,
                                    color: AppTheme.textColor,
                                    size: 17,
                                  ),
                            label: const Text('Google'),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(color: AppTheme.borderColor),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  12,
                                  16,
                                  4,
                                ),
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    'Documentos legales',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ),
                              _buildLegalDocumentLink(
                                icon: Icons.privacy_tip_outlined,
                                title: 'Política de privacidad',
                                route: 'privacy-policy',
                              ),
                              _buildLegalDocumentLink(
                                icon: Icons.description_outlined,
                                title: 'Términos y condiciones',
                                route: 'terms',
                              ),
                              _buildLegalDocumentLink(
                                icon: Icons.cookie_outlined,
                                title: 'Cookies y tecnologías de rastreo',
                                route: 'tracking-policy',
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        CheckboxListTile(
                          dense: true,
                          visualDensity: VisualDensity.compact,
                          contentPadding: EdgeInsets.zero,
                          controlAffinity: ListTileControlAffinity.leading,
                          title: const Text(
                            'Acepto los Términos y Condiciones',
                            style: TextStyle(fontSize: 13),
                          ),
                          value: _terminos,
                          onChanged: (value) {
                            setState(() {
                              _terminos = value!;
                              if (_terminos) _errorTerminos = null;
                            });
                          },
                        ),
                        if (_errorTerminos != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              _errorTerminos!,
                              style: const TextStyle(
                                color: AppTheme.errorColor,
                              ),
                            ),
                          ),
                        if (_errorGeneral != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              _errorGeneral!,
                              style: const TextStyle(
                                color: AppTheme.errorColor,
                              ),
                            ),
                          ),
                        const SizedBox(height: 18),
                        CelebrationButton(
                          onPressed: _isLoadingEmail
                              ? null
                              : () async {
                                  if (_isLoadingEmail) return;

                                  if (!_terminos) {
                                    setState(
                                      () => _errorTerminos =
                                          'Debes aceptar los términos',
                                    );
                                    return;
                                  }

                                  if (myFormKey.currentState!.validate() &&
                                      _terminos) {
                                    if (!_hasBirthday()) return;
                                    FocusScope.of(context).unfocus();
                                    setState(() {
                                      _isLoadingEmail = true;
                                      _errorGeneral = null;
                                    });

                                    try {
                                      final user = await authService
                                          .registerWithEmail(
                                            _email.text,
                                            _passwordController.text,
                                            _birthdayController.text,
                                            _getPreferences(),
                                          );
                                      if (user != null && context.mounted) {
                                        Navigator.pushNamedAndRemoveUntil(
                                          context,
                                          'dashboard',
                                          (route) => false,
                                        );
                                      }
                                    } on FirebaseAuthException catch (e) {
                                      if (!mounted) return;
                                      setState(() {
                                        _errorGeneral = e.message;
                                      });
                                    } finally {
                                      if (mounted) {
                                        setState(() => _isLoadingEmail = false);
                                      }
                                    }
                                  }
                                },
                          child: _isLoadingEmail
                              ? const CircularProgressIndicator(
                                  color: Colors.white,
                                )
                              : const Text('Registrarme'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
