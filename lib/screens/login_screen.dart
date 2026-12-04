import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:birthday_calendar/theme/app_theme.dart';
import 'package:birthday_calendar/widgets/celebration_header.dart';
import 'package:flutter/material.dart';
import 'package:birthday_calendar/services/authentication_services.dart';
import 'package:firebase_auth/firebase_auth.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _viewPass = true;
  bool _isLoading = false;
  bool _isLoadingGoogle = false;

  String? _errorGeneral;

  final authService = AuthService();

  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();

  final _formKey = GlobalKey<FormState>();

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
                          'Bienvenido',
                          style: TextStyle(
                            color: AppTheme.textColor,
                            fontSize: 27,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Inicia sesión para continuar',
                          style: TextStyle(
                            color: AppTheme.mutedTextColor,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 22),
                        Form(
                          key: _formKey,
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
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),
                              TextFormField(
                                controller: _password,
                                decoration: InputDecoration(
                                  labelText: 'Contraseña',
                                  hintText: 'Tu contraseña',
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
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Obligatorio';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 4),
                              Align(
                                alignment: Alignment.centerRight,
                                child: TextButton(
                                  onPressed: () async {
                                    if (_email.text.isEmpty) {
                                      setState(() {
                                        _errorGeneral = 'Introduce tu email para recuperar la contraseña';
                                      });
                                      return;
                                    }

                                    try {
                                      await authService.sendPasswordResetEmail(
                                        _email.text,
                                      );
                                      if (!mounted) return;
                                      setState(() {
                                        _errorGeneral =
                                            'Correo de recuperación enviado';
                                      });
                                    } on FirebaseAuthException catch (e) {
                                      if (!mounted) return;
                                      setState(() {
                                        _errorGeneral = e.message;
                                      });
                                    }
                                  },
                                  child: const Text(
                                    '¿Has olvidado la contraseña?',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (_errorGeneral != null)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Text(
                              _errorGeneral!,
                              style: const TextStyle(
                                color: AppTheme.errorColor,
                              ),
                            ),
                          ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: _isLoading
                              ? const Center(child: CircularProgressIndicator())
                              : ElevatedButton(
                                  onPressed: () async {
                                    if (_isLoading) return;

                                    if (_formKey.currentState!.validate()) {
                                      FocusScope.of(context).unfocus();
                                      setState(() {
                                        _isLoading = true;
                                        _errorGeneral = null;
                                      });

                                      try {
                                        final user =
                                            await authService.LogInWithEmail(
                                              _email.text,
                                              _password.text,
                                            );
                                        if (user != null && context.mounted) {
                                          Navigator.pushNamed(
                                            context,
                                            'dashboard',
                                          );
                                        }
                                      } on FirebaseAuthException catch (e) {
                                        if (!mounted) return;
                                        setState(() {
                                          _errorGeneral = e.message;
                                        });
                                      } finally {
                                        if (mounted) {
                                          setState(() => _isLoading = false);
                                        }
                                      }
                                    }
                                  },
                                  child: const Text('Iniciar sesión'),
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
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                              ),
                            ),
                            onPressed: () async {
                              if (_isLoadingGoogle) return;

                              setState(() {
                                _isLoadingGoogle = true;
                                _errorGeneral = null;
                              });

                              try {
                                final user = await authService
                                    .signInWithGoogle();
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
                        const SizedBox(height: 28),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              '¿No tienes cuenta?',
                              style: TextStyle(color: AppTheme.textColor),
                            ),
                            TextButton(
                              onPressed: () =>
                                  Navigator.pushNamed(context, 'register'),
                              child: const Text(
                                'Regístrate aquí',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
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
