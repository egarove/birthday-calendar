import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:birthday_calendar/services/firestore_services.dart';
import 'package:birthday_calendar/services/gift_recommendation_service.dart';
import 'package:birthday_calendar/services/ad_service.dart';
import 'package:birthday_calendar/theme/app_theme.dart';
import 'package:birthday_calendar/widgets/celebration_button.dart';
import 'package:shared_preferences/shared_preferences.dart';

class EditScreen extends StatefulWidget {
  const EditScreen({super.key});

  @override
  State<EditScreen> createState() => _EditScreenState();
}

class _EditScreenState extends State<EditScreen> {
  static const _sexOptions = [
    'Femenino',
    'Masculino',
    'Otro',
    'Prefiero no decirlo',
  ];
  static const _relationshipOptions = ['Familiar', 'Pareja', 'Amigo'];

  // Controllers para los inputs
  final TextEditingController nameController = TextEditingController();
  final TextEditingController birthdayController = TextEditingController();
  final TextEditingController preferenceController = TextEditingController();
  final TextEditingController pastGiftController = TextEditingController();
  final List<String> preferences = [];
  final List<String> pastGifts = [];

  // Nombre original (para detectar cambios de ID)
  String originalName = '';
  String? _sex;
  String? _relationship;

  // Service de Firestore
  final firestoreService = FirestoreService();
  final giftRecommendationService = GiftRecommendationService();

  bool initialized = false;
  bool loadingPreferences = true;
  bool loadingPastGifts = true;
  bool saving = false;
  bool predictingGift = false;
  bool modelStatusLoaded = false;
  bool modelDownloaded = false;
  bool modelDownloading = false;
  double? modelDownloadProgress;
  String? preferencesError;
  String? pastGiftsError;
  String? giftRecommendation;
  late final Future<bool> privacyOptionsRequired;

  // Form key para validación
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    privacyOptionsRequired = AdService.instance.privacyOptionsRequired;
    _loadModelDownloadStatus();
  }

  Future<void> _loadModelDownloadStatus() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      if (mounted) {
        setState(() {
          modelDownloaded = preferences.getBool('giftModelDownloaded') ?? false;
          modelStatusLoaded = true;
        });
      }
    } catch (error, stackTrace) {
      developer.log(
        'No se pudo leer el estado de descarga del modelo.',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        setState(() => modelStatusLoaded = true);
      }
    }
  }

  String _initials(String value) {
    final parts = value
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty);
    return parts.take(2).map((part) => part[0].toUpperCase()).join();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    // Inicializamos solo una vez los datos recibidos por navegación
    if (!initialized) {
      final Map argumentos = ModalRoute.of(context)!.settings.arguments as Map;

      // Las preferencias y regalos están en subcolecciones identificadas por
      // el nombre original, que también permite borrar el documento anterior.
      nameController.text = argumentos['nombre'];
      birthdayController.text = argumentos['cumpleaños'];
      final savedSex = argumentos['sexo'];
      _sex = _sexOptions.contains(savedSex) ? savedSex as String : null;
      final savedRelationship = argumentos['relacion'];
      _relationship = _relationshipOptions.contains(savedRelationship)
          ? savedRelationship as String
          : null;
      originalName = argumentos['nombre'];

      initialized = true;
      _loadPreferences(originalName);
      _loadPastGifts(originalName);
    }
  }

  Future<void> _loadPreferences(String birthdayName) async {
    try {
      final loadedPreferences = await firestoreService.getBirthdayPreferences(
        birthdayName,
      );
      const relationshipPrefix = 'Relación: ';
      String? legacyRelationship;
      for (final preference in loadedPreferences) {
        if (preference.startsWith(relationshipPrefix)) {
          final candidate = preference.substring(relationshipPrefix.length);
          if (_relationshipOptions.contains(candidate)) {
            legacyRelationship = candidate;
          }
        }
      }
      final tastes = loadedPreferences
          .where((preference) => !preference.startsWith(relationshipPrefix))
          .toList();
      if (mounted) {
        setState(() {
          preferences
            ..clear()
            ..addAll(tastes);
          _relationship ??= legacyRelationship;
          preferencesError = null;
          loadingPreferences = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          preferencesError = error.toString();
          loadingPreferences = false;
        });
      }
    }
  }

  Future<void> _loadPastGifts(String birthdayName) async {
    try {
      final loadedGifts = await firestoreService.getBirthdayPastGifts(
        birthdayName,
      );
      if (mounted) {
        setState(() {
          pastGifts
            ..clear()
            ..addAll(loadedGifts);
          pastGiftsError = null;
          loadingPastGifts = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          pastGiftsError = error.toString();
          loadingPastGifts = false;
        });
      }
    }
  }

  void _addPreference() {
    final preference = preferenceController.text.trim();
    if (preference.isEmpty) return;

    setState(() {
      preferences.add(preference);
      preferenceController.clear();
      giftRecommendation = null;
    });
  }

  void _addPastGift() {
    final gift = pastGiftController.text.trim();
    if (gift.isEmpty) return;

    setState(() {
      pastGifts.add(gift);
      pastGiftController.clear();
      giftRecommendation = null;
    });
  }

  Future<void> _selectBirthday() async {
    var initialDate = DateTime(2000, 1, 1);
    final parts = birthdayController.text.split('-');
    if (parts.length == 2 || parts.length == 3) {
      final day = int.tryParse(parts[0]);
      final month = int.tryParse(parts[1]);
      final year = parts.length == 3 ? int.tryParse(parts[2]) : 2000;
      if (day != null &&
          month != null &&
          year != null &&
          day >= 1 &&
          month >= 1 &&
          month <= 12) {
        final daysInMonth = [31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
        if (day <= daysInMonth[month - 1]) {
          initialDate = DateTime(year, month, day);
        }
      }
    }
    final today = DateTime.now();
    final firstSelectableDate = DateTime(1900);
    final lastSelectableDate = DateTime(today.year, today.month, today.day);
    if (initialDate.isBefore(firstSelectableDate)) {
      initialDate = firstSelectableDate;
    } else if (initialDate.isAfter(lastSelectableDate)) {
      initialDate = lastSelectableDate;
    }

    final selected = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstSelectableDate,
      lastDate: lastSelectableDate,
      helpText: 'Selecciona el cumpleaños',
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
    );

    if (selected != null) {
      setState(() {
        birthdayController.text =
            '${selected.day.toString().padLeft(2, '0')}-${selected.month.toString().padLeft(2, '0')}-${selected.year}';
      });
    }
  }

  Future<void> _predictGift() async {
    if (!_formKey.currentState!.validate()) return;

    if (preferences.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Añade al menos un gusto para predecir un regalo.'),
        ),
      );
      return;
    }

    final isRetry = giftRecommendation != null;
    setState(() {
      predictingGift = true;
      modelDownloading = false;
      modelDownloadProgress = null;
    });

    try {
      if (isRetry) {
        await AdService.instance.showInterstitialForRetry();
      }
      if (!mounted) return;
      setState(() => giftRecommendation = null);

      final recommendation = await giftRecommendationService.recommendGift(
        preferences: preferences,
        pastGifts: pastGifts,
        birthday: birthdayController.text.trim(),
        sex: _sex == 'Prefiero no decirlo' ? null : _sex,
        relationship: _relationship,
        onDownloadProgress: (progress) {
          if (mounted) {
            setState(() {
              modelDownloading = true;
              modelDownloadProgress = progress;
            });
          }
        },
        onModelLoaded: () async {
          if (mounted) {
            setState(() {
              modelDownloaded = true;
              modelStatusLoaded = true;
            });
          }
          await _saveModelDownloadStatus();
        },
      );
      if (mounted) {
        setState(() => giftRecommendation = recommendation);
      }
    } catch (error, stackTrace) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('No se pudo predecir un regalo: $error'),
            duration: const Duration(seconds: 6),
          ),
        );
      } else {
        developer.log(
          'Falló la recomendación local de un regalo.',
          error: error,
          stackTrace: stackTrace,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          predictingGift = false;
          modelDownloading = false;
          modelDownloadProgress = null;
        });
      }
    }
  }

  Future<void> _saveModelDownloadStatus() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool('giftModelDownloaded', true);
    } catch (error, stackTrace) {
      developer.log(
        'No se pudo guardar el estado de descarga del modelo.',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  void _retryPreferences() {
    setState(() {
      loadingPreferences = true;
      preferencesError = null;
    });
    _loadPreferences(originalName);
  }

  void _retryPastGifts() {
    setState(() {
      loadingPastGifts = true;
      pastGiftsError = null;
    });
    _loadPastGifts(originalName);
  }

  Widget _buildItemEditor({
    required String title,
    required String itemLabel,
    required String hint,
    required String emptyMessage,
    required String errorMessage,
    required bool loading,
    required String? error,
    required List<String> items,
    required TextEditingController controller,
    required VoidCallback onAdd,
    required ValueChanged<int> onRemove,
    required VoidCallback onRetry,
  }) {
    return Column(
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AppTheme.textColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (loading)
          const Padding(
            padding: EdgeInsets.all(12),
            child: CircularProgressIndicator(),
          )
        else if (error != null)
          Column(
            children: [
              Text(
                '$errorMessage: $error',
                style: TextStyle(color: Colors.red.shade700),
              ),
              TextButton(onPressed: onRetry, child: const Text('Reintentar')),
            ],
          )
        else ...[
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  decoration: InputDecoration(
                    labelText: itemLabel,
                    hintText: hint,
                    border: const OutlineInputBorder(),
                  ),
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => onAdd(),
                ),
              ),
              IconButton(
                tooltip: itemLabel,
                icon: const Icon(Icons.add_circle_outline),
                onPressed: onAdd,
              ),
            ],
          ),
          if (items.isEmpty)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 10),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border.all(color: AppTheme.borderColor),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                emptyMessage,
                style: const TextStyle(color: AppTheme.mutedTextColor),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                children: items.asMap().entries.map((entry) {
                  const chipColors = [
                    AppTheme.softBlueColor,
                    Color(0xFFFFE6A6),
                    AppTheme.softMintColor,
                    AppTheme.softPurpleColor,
                  ];
                  return InputChip(
                    label: Text(entry.value),
                    backgroundColor: chipColors[entry.key % chipColors.length],
                    side: BorderSide.none,
                    onDeleted: () => onRemove(entry.key),
                  );
                }).toList(),
              ),
            ),
        ],
      ],
    );
  }

  void _showSaveError(Object error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('No se pudieron guardar los cambios: $error')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // AppBar simple y limpia
      appBar: AppBar(
        title: const Text('Editar cumpleaños'),
        centerTitle: false,
      ),

      body: Container(
        width: double.infinity,
        height: double.infinity,
        color: AppTheme.backgroundColor,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: CircleAvatar(
                        radius: 28,
                        backgroundColor: AppTheme.softPurpleColor,
                        child: Text(
                          _initials(originalName),
                          style: const TextStyle(
                            color: AppTheme.textColor,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // INPUT NOMBRE
                    TextFormField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: "Nombre",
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
                        labelText: "Cumpleaños",
                        hintText: "01-12-1990",
                        helperText: "Formato día-mes-año",
                        border: OutlineInputBorder(),
                      ),
                      onTap: _selectBirthday,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return "La fecha es requerida";
                        }
                        if (!_isValidDateFormat(value)) {
                          return "Selecciona una fecha válida";
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 25),

                    const SizedBox(height: 12),

                    DropdownButtonFormField<String>(
                      initialValue: _sex,
                      decoration: const InputDecoration(
                        labelText: 'Sexo',
                        border: OutlineInputBorder(),
                      ),
                      items: _sexOptions
                          .map(
                            (sex) =>
                                DropdownMenuItem(value: sex, child: Text(sex)),
                          )
                          .toList(),
                      onChanged: (value) => setState(() => _sex = value),
                    ),

                    const SizedBox(height: 12),

                    DropdownButtonFormField<String>(
                      key: ValueKey(_relationship),
                      initialValue: _relationship,
                      decoration: const InputDecoration(
                        labelText: '¿Qué relación tienes con esta persona?',
                        border: OutlineInputBorder(),
                      ),
                      items: _relationshipOptions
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

                    const SizedBox(height: 25),

                    _buildItemEditor(
                      title: 'Gustos y preferencias',
                      itemLabel: 'Añadir un gusto',
                      hint: 'Ej.: chocolate negro',
                      emptyMessage: 'Todavía no hay gustos guardados',
                      errorMessage: 'No se pudieron cargar los gustos',
                      loading: loadingPreferences,
                      error: preferencesError,
                      items: preferences,
                      controller: preferenceController,
                      onAdd: _addPreference,
                      onRemove: (index) {
                        setState(() {
                          preferences.removeAt(index);
                          giftRecommendation = null;
                        });
                      },
                      onRetry: _retryPreferences,
                    ),

                    const SizedBox(height: 20),

                    _buildItemEditor(
                      title: 'Regalos pasados',
                      itemLabel: 'Añadir un regalo',
                      hint: 'Ej.: libro de cocina',
                      emptyMessage: 'Todavía no hay regalos guardados',
                      errorMessage: 'No se pudieron cargar los regalos',
                      loading: loadingPastGifts,
                      error: pastGiftsError,
                      items: pastGifts,
                      controller: pastGiftController,
                      onAdd: _addPastGift,
                      onRemove: (index) {
                        setState(() {
                          pastGifts.removeAt(index);
                          giftRecommendation = null;
                        });
                      },
                      onRetry: _retryPastGifts,
                    ),

                    const SizedBox(height: 25),

                    CelebrationButton(
                      onPressed:
                          predictingGift ||
                              loadingPreferences ||
                              loadingPastGifts ||
                              preferencesError != null ||
                              pastGiftsError != null
                          ? null
                          : _predictGift,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (predictingGift)
                            const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          else
                            const Icon(Icons.card_giftcard),
                          const SizedBox(width: 8),
                          Text(
                            predictingGift
                                ? 'Cargando modelo y prediciendo...'
                                : giftRecommendation == null
                                ? 'Predecir regalo'
                                : 'Probar otro regalo',
                          ),
                        ],
                      ),
                    ),
                    if (giftRecommendation != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(color: AppTheme.borderColor),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const ListTile(
                          dense: true,
                          visualDensity: VisualDensity.compact,
                          leading: Icon(
                            Icons.info_outline,
                            color: AppTheme.primaryColor,
                          ),
                          title: Text(
                            'Al pedir otra sugerencia, aparecerá un anuncio a '
                            'pantalla completa.',
                            style: TextStyle(fontSize: 14, height: 1.35),
                          ),
                        ),
                      ),
                    ],
                    if (predictingGift &&
                        (!modelDownloaded || modelDownloading)) ...[
                      const SizedBox(height: 8),
                      Text(
                        modelDownloadProgress == null
                            ? 'Descargando el modelo (unos 1 GB)...'
                            : 'Descargando el modelo '
                                  '(${(modelDownloadProgress! * 100).round()}%)...',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12),
                      ),
                      const SizedBox(height: 6),
                      LinearProgressIndicator(value: modelDownloadProgress),
                    ] else if (modelStatusLoaded && !modelDownloaded) ...[
                      const SizedBox(height: 8),
                      const Text(
                        'La primera vez se descargará un modelo de unos 1 GB. '
                        'Después, las recomendaciones se generan en el dispositivo.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12),
                      ),
                    ],
                    if (giftRecommendation != null) ...[
                      const SizedBox(height: 12),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Regalo recomendado',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 8),
                              Text(giftRecommendation!),
                            ],
                          ),
                        ),
                      ),
                    ],
                    FutureBuilder<bool>(
                      future: privacyOptionsRequired,
                      builder: (context, snapshot) {
                        if (snapshot.data != true) {
                          return const SizedBox.shrink();
                        }
                        return TextButton(
                          onPressed: AdService.instance.showPrivacyOptions,
                          child: const Text(
                            'Opciones de privacidad de anuncios',
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 25),

                    // BOTÓN ACTUALIZAR
                    CelebrationButton(
                      onPressed:
                          loadingPreferences ||
                              loadingPastGifts ||
                              preferencesError != null ||
                              pastGiftsError != null ||
                              saving
                          ? null
                          : () async {
                              if (!_formKey.currentState!.validate()) return;

                              setState(() => saving = true);
                              try {
                                await firestoreService.saveBirthday(
                                  nameController.text,
                                  birthdayController.text,
                                  sex: _sex,
                                  relationship: _relationship,
                                );
                                await firestoreService.saveBirthdayPreferences(
                                  nameController.text,
                                  preferences,
                                );
                                await firestoreService.saveBirthdayPastGifts(
                                  nameController.text,
                                  pastGifts,
                                );
                                // El nombre también es la clave del documento:
                                // al cambiarlo, se crea el nuevo y se elimina el anterior.
                                if (originalName != nameController.text) {
                                  await firestoreService
                                      .deleteBirthdayFirestore(originalName);
                                }

                                if (!context.mounted) return;
                                Navigator.pop(context);
                              } catch (error) {
                                if (mounted) {
                                  setState(() => saving = false);
                                  _showSaveError(error);
                                }
                              }
                            },
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.save),
                          SizedBox(width: 8),
                          Text('Actualizar'),
                        ],
                      ),
                    ),

                    const SizedBox(height: 10),

                    // BOTÓN BORRAR
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        label: const Text(
                          "Borrar",
                          style: TextStyle(color: Colors.red),
                        ),
                        onPressed: saving
                            ? null
                            : () async {
                                setState(() => saving = true);
                                try {
                                  await firestoreService
                                      .deleteBirthdayFirestore(originalName);
                                  if (!context.mounted) return;
                                  Navigator.pop(context);
                                } catch (error) {
                                  if (mounted) {
                                    setState(() => saving = false);
                                    _showSaveError(error);
                                  }
                                }
                              },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  bool _isValidDateFormat(String date) {
    final parts = date.split('-');
    if (parts.length == 2) {
      // Se admiten fechas antiguas sin año hasta que se actualicen.
      final legacyPattern = RegExp(
        r'^(0[1-9]|[12][0-9]|3[01])-(0[1-9]|1[012])$',
      );
      if (!legacyPattern.hasMatch(date)) return false;

      final day = int.parse(parts[0]);
      final month = int.parse(parts[1]);
      final daysInMonth = [31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
      return day <= daysInMonth[month - 1];
    }
    if (parts.length != 3) return false;

    final birthdayPattern = RegExp(
      r'^(0[1-9]|[12][0-9]|3[01])-(0[1-9]|1[012])-(19[0-9]{2}|20[0-9]{2}|2100)$',
    );
    if (!birthdayPattern.hasMatch(date)) return false;

    final day = int.parse(parts[0]);
    final month = int.parse(parts[1]);
    final year = int.parse(parts[2]);
    final birthDate = DateTime(year, month, day);
    final today = DateTime.now();

    return birthDate.year == year &&
        birthDate.month == month &&
        birthDate.day == day &&
        !birthDate.isAfter(DateTime(today.year, today.month, today.day));
  }

  @override
  void dispose() {
    // La liberación del modelo es asíncrona; se registran errores sin bloquear
    // la salida de esta pantalla.
    unawaited(
      giftRecommendationService.dispose().catchError((
        Object error,
        StackTrace stackTrace,
      ) {
        developer.log(
          'No se pudo liberar el modelo local.',
          error: error,
          stackTrace: stackTrace,
        );
      }),
    );
    // Liberamos memoria de los controllers
    nameController.dispose();
    birthdayController.dispose();
    preferenceController.dispose();
    pastGiftController.dispose();
    super.dispose();
  }
}
