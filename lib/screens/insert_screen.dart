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
  static const _tasteQuestions = {
    'Pasatiempo preferido': '¿Cuál es su pasatiempo preferido?',
    'Favorito': '¿Cuál es su videojuego, película o serie favorita?',
  };
  static const _relationships = ['Familiar', 'Pareja', 'Amigo'];
  static const _sexOptions = [
    'Femenino',
    'Masculino',
    'Otro',
    'Prefiero no decirlo',
  ];

  // Controllers de los inputs
  final TextEditingController nameController = TextEditingController();
  final TextEditingController birthdayController = TextEditingController();
  final TextEditingController ageController = TextEditingController();
  final Map<String, TextEditingController> _tasteControllers = {
    for (final question in _tasteQuestions.keys)
      question: TextEditingController(),
  };

  // Form key para validación
  final _formKey = GlobalKey<FormState>();
  String? _sex;
  String? _relationship;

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

                      TextFormField(
                        controller: ageController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Edad',
                          hintText: 'Ej.: 30',
                          suffixText: 'años',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          final input = value?.trim() ?? '';
                          if (input.isEmpty) return null;
                          final age = int.tryParse(input);
                          if (age == null || age < 1 || age > 120) {
                            return 'Introduce una edad entre 1 y 120 años';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: _sex,
                        decoration: const InputDecoration(
                          labelText: 'Sexo',
                          border: OutlineInputBorder(),
                        ),
                        items: _sexOptions
                            .map(
                              (sex) => DropdownMenuItem(
                                value: sex,
                                child: Text(sex),
                              ),
                            )
                            .toList(),
                        onChanged: (value) => setState(() => _sex = value),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: _relationship,
                        decoration: const InputDecoration(
                          labelText: '¿Qué relación tienes con esta persona?',
                          border: OutlineInputBorder(),
                        ),
                        items: _relationships
                            .map(
                              (relationship) => DropdownMenuItem(
                                value: relationship,
                                child: Text(relationship),
                              ),
                            )
                            .toList(),
                        onChanged: (value) =>
                            setState(() => _relationship = value),
                        validator: (value) =>
                            value == null ? 'Selecciona una relación' : null,
                      ),
                      const SizedBox(height: 22),

                      const Text(
                        'Un par de pistas para encontrar un buen regalo',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textColor,
                        ),
                      ),
                      const SizedBox(height: 10),
                      for (final entry in _tasteQuestions.entries) ...[
                        TextFormField(
                          controller: _tasteControllers[entry.key],
                          textInputAction: TextInputAction.next,
                          decoration: InputDecoration(
                            labelText: entry.value,
                            border: const OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],

                      const SizedBox(height: 10),

                      // BOTÓN GUARDAR
                      CelebrationButton(
                        onPressed: () async {
                          if (_formKey.currentState!.validate()) {
                            // Guardamos en Firestore
                            final name = nameController.text.trim();
                            final birthday = birthdayController.text.trim();
                            await firestoreService.saveBirthday(
                              name,
                              birthday,
                              age: int.tryParse(ageController.text.trim()),
                              sex: _sex,
                              relationship: _relationship,
                            );
                            final tastes = _tasteControllers.entries
                                .map((entry) {
                                  final answer = entry.value.text.trim();
                                  if (answer.isEmpty) return null;
                                  return '${entry.key}: $answer';
                                })
                                .whereType<String>()
                                .toSet()
                                .toList();
                            await firestoreService.saveBirthdayPreferences(
                              name,
                              tastes,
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
    ageController.dispose();
    for (final controller in _tasteControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }
}
