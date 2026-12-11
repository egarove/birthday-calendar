<img width="600" alt="ic_launcher" src="https://github.com/user-attachments/assets/daa4c59a-33a1-4400-a541-349b5a3e448f" />


# Birthday Calendar 🎂

¡Nunca más olvides un cumpleaños! **Birthday Calendar** es una aplicación móvil desarrollada con **Flutter** para guardar los cumpleaños de tus seres queridos, mantenerlos sincronizados en la nube y recibir recordatorios personalizados. También permite registrar gustos y regalos pasados para obtener ideas de regalo generadas directamente en el dispositivo.

---

## Características

- **Autenticación**: Registro e inicio de sesión con correo y contraseña o con una cuenta de Google mediante Firebase Authentication.
- **Gestión completa**: Añade, consulta, modifica y elimina cumpleaños.
- **Sincronización en la nube**: Los cumpleaños y la información asociada se almacenan en Cloud Firestore y quedan vinculados a la cuenta del usuario.
- **Búsqueda**: Encuentra rápidamente personas o fechas desde el listado principal.
- **Orden automático**: Los cumpleaños se muestran por proximidad a su próxima fecha.
- **Información para regalar**: Guarda los gustos y los regalos recibidos anteriormente de cada persona desde su ficha.
- **Recomendaciones de regalos con IA local**: Genera una propuesta y su motivo utilizando un modelo LLM descargado y ejecutado en el dispositivo. La primera ejecución requiere descargar el modelo; las recomendaciones posteriores pueden realizarse sin un servicio externo de IA.
- **Notificaciones locales inteligentes**:
  - Notificación el **día del cumpleaños** a las 00:00 (medianoche).
  - Notificación el **día de antes** a las 10:00 para que tengas tiempo de comprar un regalo.
  - Alerta de **inactividad a los 360 días** recordándote abrir la app para que las notificaciones se reprogramen.
- **Diseño adaptable**: Interfaz desarrollada con Flutter y preparada para Android.

---

## Tecnologías empleadas

- **Framework**: [Flutter](https://flutter.dev/) y Dart
- **Backend**: [Firebase](https://firebase.google.com/) — Authentication y Cloud Firestore
- **Acceso con Google**: `google_sign_in`
- **Notificaciones locales**: `flutter_local_notifications`
- **Zonas horarias**: `timezone` y `flutter_timezone`
- **IA local**: `llamadart` y `llamadart_llama_cpp_flutter`
- **Interfaz**: Material Design, Google Fonts y Font Awesome Flutter

---

## Requisitos Previos

- **Flutter SDK** 3.38.6 o superior
- **Dart SDK** 3.13 o superior
- **Android Studio** o **VS Code** con extensiones de Flutter/Dart
- Un proyecto de Firebase configurado para Authentication y Cloud Firestore
- Acceso a Google Sign-In si se desea usar el inicio de sesión con Google

---

## Capturas

<img width="400" alt="image" src="https://github.com/user-attachments/assets/82f25078-5294-4c12-acee-2c3bc09ed9c8" />
<img width="400" alt="image" src="https://github.com/user-attachments/assets/06a85fab-593e-4c8c-8e54-2843c0fa4df7" />
<img width="400" height="893" alt="image" src="https://github.com/user-attachments/assets/c39503cf-87ae-4ff1-978c-58c8dcd55188" />
<img width="399" height="892" alt="image" src="https://github.com/user-attachments/assets/db189b95-c31c-41a1-bfd2-e24e93c50884" />
<img width="400" height="892" alt="image" src="https://github.com/user-attachments/assets/f394fbd8-e277-4dda-ad5c-377cf0d38fad" />


---

## Configuración y Despliegue

### 1. Clonar el repositorio
```bash
git clone https://github.com/tu-usuario/birthday_calendar.git
cd birthday_calendar
```

### 2. Instalar dependencias
```bash
flutter pub get
```

### 3. Ejecutar la aplicación
```bash
flutter run
```

---
