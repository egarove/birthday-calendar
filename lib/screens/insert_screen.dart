import 'package:flutter/material.dart';
import 'package:birthday_calendar/services/firestore_services.dart';
import 'package:birthday_calendar/theme/app_theme.dart';
import 'package:birthday_calendar/widgets/celebration_button.dart';

class InsertScreen extends StatefulWidget {
  const InsertScreen({super.key});

  @override
  State<InsertScreen> createState() => _InsertScreenState();
}

class _InsertScreenState extends State<InsertScreen> {
  // Service de Firestore
  final firestoreService = FirestoreService();

  // Controllers de los inputs
  final TextEditingController nameController = TextEditingController();
  final TextEditingController birthdayController = TextEditingController();

  // Form key para validación
  final _formKey = GlobalKey<FormState>();

  Future<void> _selectBirthday() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: DateTime(2000, 1, 1),
      firstDate: DateTime(1900),
      lastDate: DateTime(2100, 12, 31),
      helpText: 'Selecciona el cumpleaños',
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
    );

    if (selected != null) {
      setState(() {
        birthdayController.text =
            '${selected.day.toString().padLeft(2, '0')}-${selected.month.toString().padLeft(2, '0')}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // APP BAR
      appBar: AppBar(title: const Text('Nuevo cumpleaños'), centerTitle: false),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        color: AppTheme.backgroundColor,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // INPUT NOMBRE
                      TextFormField(
                        controller: nameController,
                        decoration: const InputDecoration(
                          labelText: 'Nombre',
                          hintText: '¿De quién es?',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return "El nombre es requerido";
                          }
                          if (value.length < 2) {
                            return "El nombre debe tener al menos 2 caracteres";
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 15),

                      // INPUT CUMPLEAÑOS
                      TextFormField(
                        controller: birthdayController,
                        readOnly: true,
                        decoration: const InputDecoration(
                          labelText: 'Cumpleaños',
                          hintText: 'dd-mm',
                          helperText: "Formato día-mes (dd-mm)",
                          prefixIcon: Icon(Icons.calendar_month_outlined),
                          border: OutlineInputBorder(),
                        ),
                        onTap: _selectBirthday,
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return "La fecha es requerida";
                          }
                          if (!_isValidDateFormat(value)) {
                            return "Formato inválido. Usa dd-mm (ej: 01-12)";
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 22),

                      // BOTÓN GUARDAR
                      CelebrationButton(
                        onPressed: () async {
                          if (_formKey.currentState!.validate()) {
                            // Guardamos en Firestore
                            await firestoreService.saveBirthday(
                              nameController.text,
                              birthdayController.text,
                            );

                            // Volvemos atrás
                            if (context.mounted) {
                              Navigator.pop(context);
                            }
                          }
                        },
                        child: const Text('Añadir cumpleaños'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  bool _isValidDateFormat(String date) {
    final regex = RegExp(r'^(0[1-9]|[12][0-9]|3[01])-(0[1-9]|1[012])$');
    if (!regex.hasMatch(date)) {
      return false;
    }

    final parts = date.split('-');
    final day = int.parse(parts[0]);
    final month = int.parse(parts[1]);

    // Validar rangos válidos
    if (day < 1 || day > 31 || month < 1 || month > 12) {
      return false;
    }

    // Validar días por mes
    final daysInMonth = [31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
    if (day > daysInMonth[month - 1]) {
      return false;
    }

    return true;
  }

  @override
  void dispose() {
    // Liberar memoria de controllers
    nameController.dispose();
    birthdayController.dispose();
    super.dispose();
  }
}
