import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth authentication = FirebaseAuth.instance;
  final GoogleSignIn googleSignIn = GoogleSignIn();
  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  // Guardar usuario en Firestore
  Future<void> _saveUserInFirestore(
    User user, [
    String? birthday,
    List<String>? preferences,
  ]) async {
    final userDoc = firestore.collection('usuarios').doc(user.uid);

    final docSnapshot = await userDoc.get();
    final data = <String, dynamic>{
      'uid': user.uid,
      'email': user.email,
      'createdAt': FieldValue.serverTimestamp(),
      'provider': user.providerData.isNotEmpty
          ? user.providerData.first.providerId
          : 'email',
    };

    if (birthday != null && birthday.contains('-')) {
      final parts = birthday.split('-');
      final day = int.tryParse(parts[0]);
      final month = int.tryParse(parts[1]);
      final year = parts.length == 3 ? int.tryParse(parts[2]) : null;
      if (day != null && month != null && (parts.length == 2 || year != null)) {
        data['birthday'] = birthday;
        data['cumpleaños'] = birthday;
        data['birthdayDay'] = day;
        data['birthdayMonth'] = month;
        if (year != null) data['birthdayYear'] = year;
      }
    }

    if (preferences != null) {
      final normalizedPreferences = preferences
          .map((preference) => preference.trim())
          .where((preference) => preference.isNotEmpty)
          .toSet()
          .toList();
      data['gustos'] = normalizedPreferences;
    }

    // Crea el documento o completa los datos que falten.
    if (!docSnapshot.exists) {
      await userDoc.set(data);
    } else if (birthday != null || preferences != null) {
      await userDoc.set(data, SetOptions(merge: true));
    }
  }

  // Registro con email
  Future<UserCredential?> registerWithEmail(
    String email,
    String password, [
    String? birthday,
    List<String>? preferences,
  ]) async {
    final credential = await authentication.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    // Guardar en Firestore
    await _saveUserInFirestore(credential.user!, birthday, preferences);

    return credential;
  }

  // Login con email
  Future<UserCredential?> LogInWithEmail(String email, String password) async {
    final credential = await authentication.signInWithEmailAndPassword(
      email: email,
      password: password,
    );

    return credential;
  }

  // Google (login + registro automático)
  Future<UserCredential?> signInWithGoogle([
    String? birthday,
    List<String>? preferences,
  ]) async {
    final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
    if (googleUser == null) return null;

    final GoogleSignInAuthentication googleAuth =
        await googleUser.authentication;

    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    final userCredential = await authentication.signInWithCredential(
      credential,
    );

    //Guardar en Firestore
    await _saveUserInFirestore(userCredential.user!, birthday, preferences);

    return userCredential;
  }

  // Logout
  Future<void> signOut() async {
    await Future.wait([authentication.signOut(), googleSignIn.signOut()]);
  }

  // Usuario actual
  User? get currentUser => authentication.currentUser;

  bool get currentUserUsesPassword =>
      currentUser?.providerData.any(
        (provider) => provider.providerId == 'password',
      ) ??
      false;

  Future<void> reauthenticateCurrentUser({String? password}) async {
    final user = currentUser;
    if (user == null) {
      throw StateError('No hay una sesión activa');
    }

    if (currentUserUsesPassword) {
      final email = user.email;
      if (email == null || password == null || password.isEmpty) {
        throw ArgumentError('Introduce la contraseña de tu cuenta');
      }
      final credential = EmailAuthProvider.credential(
        email: email,
        password: password,
      );
      await user.reauthenticateWithCredential(credential);
      return;
    }

    if (user.providerData.any(
      (provider) => provider.providerId == 'google.com',
    )) {
      final googleUser = await googleSignIn.signIn();
      if (googleUser == null) {
        throw StateError('Se canceló la verificación con Google');
      }
      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      await user.reauthenticateWithCredential(credential);
      return;
    }

    throw UnsupportedError(
      'No se puede verificar este método de inicio de sesión',
    );
  }

  Future<void> deleteCurrentAccount() async {
    final user = currentUser;
    if (user == null) {
      throw StateError('No hay una sesión activa');
    }

    await user.delete();
  }

  Future<void> signOutGoogleProvider() async {
    if (currentUser?.providerData.any(
          (provider) => provider.providerId == 'google.com',
        ) ??
        false) {
      await googleSignIn.signOut();
    }
  }

  Future<Map<String, dynamic>> getCurrentUserProfile() async {
    final user = currentUser;
    if (user == null) {
      throw StateError('No hay una sesión activa');
    }

    final snapshot = await firestore.collection('usuarios').doc(user.uid).get();
    return snapshot.data() ?? <String, dynamic>{};
  }

  Future<bool> updateProfile({
    required String email,
    required String displayName,
    required DateTime? birthday,
    required List<String> preferences,
  }) async {
    final user = currentUser;
    if (user == null) {
      throw StateError('No hay una sesión activa');
    }

    final normalizedEmail = email.trim();
    if (normalizedEmail.isEmpty) {
      throw ArgumentError('El correo electrónico es obligatorio');
    }

    final emailChangePending = user.email != normalizedEmail;
    if (emailChangePending) {
      await user.verifyBeforeUpdateEmail(normalizedEmail);
    }

    final data = <String, dynamic>{
      'email': user.email,
      'displayName': displayName.trim(),
      'gustos': preferences
          .map((preference) => preference.trim())
          .where((preference) => preference.isNotEmpty)
          .toSet()
          .toList(),
    };

    if (birthday != null) {
      final formattedBirthday =
          '${birthday.day.toString().padLeft(2, '0')}-'
          '${birthday.month.toString().padLeft(2, '0')}-${birthday.year}';
      data.addAll({
        'birthday': formattedBirthday,
        'cumpleaños': formattedBirthday,
        'birthdayDay': birthday.day,
        'birthdayMonth': birthday.month,
        'birthdayYear': birthday.year,
      });
    }

    await firestore
        .collection('usuarios')
        .doc(user.uid)
        .set(data, SetOptions(merge: true));
    return emailChangePending;
  }

  //mandar correo para reestablecer contraseña
  Future<void> sendPasswordResetEmail(String email) async {
    await authentication.sendPasswordResetEmail(email: email);
  }
}
