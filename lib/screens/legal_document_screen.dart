import 'package:flutter/material.dart';
import 'package:birthday_calendar/theme/app_theme.dart';

enum LegalDocument { privacy, terms, tracking }

class LegalDocumentScreen extends StatelessWidget {
  const LegalDocumentScreen({super.key, required this.document});

  final LegalDocument document;

  _LegalDocumentContent get _content => switch (document) {
    LegalDocument.privacy => const _LegalDocumentContent(
      title: 'Política de privacidad',
      introduction:
          'Esta información describe el tratamiento de datos previsto según '
          'la implementación actual de Birthday Calendar. Los campos entre '
          'corchetes deben completarse y el texto debe revisarse antes de '
          'publicar la aplicación.',
      sections: [
        _LegalSection(
          title: 'Responsable del tratamiento',
          body:
              '[COMPLETAR: nombre o razón social, NIF/CIF, domicilio y correo '
              'de contacto del responsable.]',
        ),
        _LegalSection(
          title: 'Datos tratados y finalidades',
          body:
              'La cuenta puede incluir correo electrónico, identificador de '
              'Firebase y proveedor de inicio de sesión. La app guarda los '
              'nombres y cumpleaños que introduce el usuario, sus preferencias '
              'y regalos pasados, y la fecha de última visita. Firebase '
              'Authentication procesa la autenticación; la contraseña no se '
              'guarda en Firestore. Estos datos se usan para ofrecer la cuenta, '
              'sincronizar la información y generar recordatorios y sugerencias '
              'de regalos. El modelo de sugerencias se ejecuta en el dispositivo. '
              'En Android, Google Mobile Ads puede tratar datos del dispositivo, '
              'identificadores publicitarios y datos de interacción con anuncios, '
              'según la configuración y las opciones de consentimiento.',
        ),
        _LegalSection(
          title: 'Base jurídica',
          body:
              '[COMPLETAR la base jurídica aplicable a cada finalidad y, si '
              'corresponde, cómo se obtiene y retira el consentimiento. La '
              'aceptación de los términos no debe presentarse como consentimiento '
              'para publicidad o analítica opcional.]',
        ),
        _LegalSection(
          title: 'Proveedores y transferencias',
          body:
              'La app utiliza Firebase Authentication, Cloud Firestore y '
              'Firebase Cloud Messaging, servicios de Google, además de Google '
              'Sign-In. El archivo del modelo se descarga desde Hugging Face; '
              'la inferencia se realiza localmente. [COMPLETAR proveedores, '
              'ubicación del tratamiento, garantías y transferencias '
              'internacionales aplicables.]',
        ),
        _LegalSection(
          title: 'Notificaciones y conservación',
          body:
              'La app puede solicitar permiso para notificaciones y obtener un '
              'token de Firebase Cloud Messaging; también programa recordatorios '
              'locales. [COMPLETAR plazos de conservación, criterios de borrado '
              'y cómo eliminar la cuenta y sus datos. Actualmente la app no '
              'incluye una opción para eliminar la cuenta completa.]',
        ),
        _LegalSection(
          title: 'Derechos y contacto',
          body:
              'Puedes solicitar acceso, rectificación, supresión, oposición, '
              'limitación, portabilidad y retirar el consentimiento cuando '
              'proceda escribiendo a [COMPLETAR correo de contacto]. También '
              'puedes reclamar ante la autoridad de protección de datos '
              'competente (en España, la AEPD).',
        ),
      ],
    ),
    LegalDocument.terms => const _LegalDocumentContent(
      title: 'Términos y condiciones',
      introduction:
          'Estos términos regulan el uso de Birthday Calendar. Completa los '
          'datos identificativos y somete el texto a revisión legal antes de '
          'publicar la aplicación.',
      sections: [
        _LegalSection(
          title: 'Titular y contacto',
          body:
              '[COMPLETAR: nombre o razón social, NIF/CIF, domicilio y correo '
              'de contacto del titular, conforme a los requisitos aplicables.]',
        ),
        _LegalSection(
          title: 'Servicio y cuenta',
          body:
              'La app permite guardar cumpleaños y preferencias, programar '
              'recordatorios y obtener sugerencias de regalos. El usuario debe '
              'proporcionar información que esté autorizado a utilizar y '
              'mantener la seguridad de sus credenciales.',
        ),
        _LegalSection(
          title: 'Uso aceptable',
          body:
              'No se permite usar la app para fines ilícitos, interferir con '
              'su funcionamiento, vulnerar derechos de terceros ni introducir '
              'contenido para el que no se tengan derechos o autorización.',
        ),
        _LegalSection(
          title: 'Propiedad intelectual',
          body:
              'El código, diseño, textos y elementos de la app pertenecen a '
              '[COMPLETAR titular y derechos] o se utilizan bajo sus licencias '
              'correspondientes. Estos términos no transfieren derechos de '
              'propiedad intelectual al usuario.',
        ),
        _LegalSection(
          title: 'Disponibilidad y responsabilidad',
          body:
              '[COMPLETAR límites de responsabilidad permitidos por ley, '
              'condiciones de disponibilidad del servicio y tratamiento de '
              'errores o interrupciones. No excluir derechos irrenunciables '
              'del consumidor.]',
        ),
        _LegalSection(
          title: 'Ley aplicable y jurisdicción',
          body:
              '[COMPLETAR ley aplicable y jurisdicción, respetando las normas '
              'imperativas de protección al consumidor que correspondan.]',
        ),
      ],
    ),
    LegalDocument.tracking => const _LegalDocumentContent(
      title: 'Cookies y tecnologías de rastreo',
      introduction:
          'Las apps móviles pueden usar identificadores y SDKs en lugar de '
          'cookies web. Esta descripción se basa en las dependencias y el '
          'código actuales; debe actualizarse cuando cambien.',
      sections: [
        _LegalSection(
          title: 'Tecnologías utilizadas actualmente',
          body:
              'La app integra Firebase Authentication, Cloud Firestore, Firebase '
              'Cloud Messaging y Google Sign-In. Las notificaciones de cumpleaños '
              'se programan localmente y Firebase Cloud Messaging puede obtener '
              'un token tras solicitar permisos. La app también descarga un '
              'modelo desde Hugging Face y ejecuta las sugerencias en el '
              'dispositivo.',
        ),
        _LegalSection(
          title: 'Analítica y publicidad',
          body:
              'En Android, Google Mobile Ads muestra anuncios intersticiales '
              'cuando se solicita otra sugerencia de regalo. El SDK de UMP '
              'gestiona los formularios de consentimiento y, cuando se exige, '
              'la app ofrece un acceso a las opciones de privacidad. En iOS no '
              'se ha configurado publicidad. Google Analytics no está integrado. '
              'La aceptación de los términos no sustituye el consentimiento '
              'para publicidad personalizada.',
        ),
        _LegalSection(
          title: 'Proveedores y configuración',
          body:
              '[COMPLETAR el inventario final de SDKs, datos técnicos que '
              'recopilan, finalidades, duración, proveedores y opciones de '
              'consentimiento, verificándolo con la configuración de Firebase '
              'y de cada proveedor.]',
        ),
      ],
    ),
  };

  @override
  Widget build(BuildContext context) {
    final content = _content;

    return Scaffold(
      appBar: AppBar(title: Text(content.title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.softPeachColor,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              content.introduction,
              style: const TextStyle(color: AppTheme.textColor, height: 1.45),
            ),
          ),
          const SizedBox(height: 12),
          for (final section in content.sections)
            Card(
              margin: const EdgeInsets.only(top: 8),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      section.title,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    Text(section.body, style: const TextStyle(height: 1.45)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _LegalDocumentContent {
  const _LegalDocumentContent({
    required this.title,
    required this.introduction,
    required this.sections,
  });

  final String title;
  final String introduction;
  final List<_LegalSection> sections;
}

class _LegalSection {
  const _LegalSection({required this.title, required this.body});

  final String title;
  final String body;
}
