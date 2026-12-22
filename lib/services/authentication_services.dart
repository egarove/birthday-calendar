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

  //mandar correo para reestablecer contraseña
  Future<void> sendPasswordResetEmail(String email) async {
    await authentication.sendPasswordResetEmail(email: email);
  }
}
