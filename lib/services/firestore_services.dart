import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreService {
  final FirebaseAuth authentication = FirebaseAuth.instance;
  final GoogleSignIn googleSignIn = GoogleSignIn();
  final FirebaseFirestore firestore = FirebaseFirestore.instance;

  Future<void> saveBirthday(
    String name,
    String birthday, {
    String? sex,
    String? relationship,
  }) async {
    final uid = authentication.currentUser!.uid;
    final data = <String, dynamic>{
      'nombre': name,
      'cumpleaños': birthday,
      'sexo': sex,
      'relacion': relationship,
    };
    await firestore
        .collection('usuarios')
        .doc(uid)
        .collection('cumpleaños')
        .doc(name)
        .set(data);
  }

  Future<bool> addSharedBirthday(String name, String birthday) async {
    final user = authentication.currentUser;
    if (user == null) {
      throw StateError('Inicia sesión para añadir este cumpleaños');
    }

    final normalizedName = name.trim();
    if (normalizedName.isEmpty ||
        normalizedName.length > 100 ||
        normalizedName.contains('/')) {
      throw ArgumentError('El nombre compartido no es válido');
    }

    final parts = birthday.split('-');
    final day = parts.length == 2 ? int.tryParse(parts[0]) : null;
    final month = parts.length == 2 ? int.tryParse(parts[1]) : null;
    if (day == null || month == null) {
      throw ArgumentError('La fecha compartida no es válida');
    }
    final parsedDate = DateTime(2000, month, day);
    if (parsedDate.day != day || parsedDate.month != month) {
      throw ArgumentError('La fecha compartida no es válida');
    }

    final birthdayReference = firestore
        .collection('usuarios')
        .doc(user.uid)
        .collection('cumpleaños')
        .doc(normalizedName);
    return firestore.runTransaction<bool>((transaction) async {
      final existingBirthday = await transaction.get(birthdayReference);
      if (existingBirthday.exists) return false;

      transaction.set(birthdayReference, {
        'nombre': normalizedName,
        'cumpleaños': birthday,
        'sexo': null,
        'relacion': null,
      });
      return true;
    });
  }

  // devuelve los cumpleaños del usuario actual
  Future<List> getBirthdays() async {
    List birthdays = [];

    final uid = authentication.currentUser!.uid;
    CollectionReference collectionReferenceBirthdays = firestore
        .collection('usuarios')
        .doc(uid)
        .collection('cumpleaños');

    QuerySnapshot queryBirthdays = await collectionReferenceBirthdays.get();
    for (var documento in queryBirthdays.docs) {
      final Map<String, dynamic> data =
          documento.data() as Map<String, dynamic>;
      final birthday = {
        "nombre": data['nombre'],
        "cumpleaños": data['cumpleaños'],
        "sexo": data['sexo'],
        "relacion": data['relacion'],
      };
      birthdays.add(birthday);
    }
    //ordenamos los cumpleaños antes de devolverlos
    birthdays.sort((birth1, birth2) {
      final now = DateTime.now();

      DateTime nextBirthday(String birthday) {
        final parts = birthday.split('-');

        final day = int.parse(parts[0]);
        final month = int.parse(parts[1]);

        var date = DateTime(now.year, month, day);

        // Si ya pasó este año, usar el año siguiente
        if (date.isBefore(now)) {
          date = DateTime(now.year + 1, month, day);
        }

        return date;
      }

      final date1 = nextBirthday(birth1['cumpleaños']);
      final date2 = nextBirthday(birth2['cumpleaños']);

      return date1.compareTo(date2);
    });
    return birthdays;
  }

  // Eliminar cumpleaños de Firestore
  Future<void> deleteBirthdayFirestore(String name) async {
    final uid = authentication.currentUser!.uid;
    final birthdayReference = firestore
        .collection('usuarios')
        .doc(uid)
        .collection('cumpleaños')
        .doc(name);
    await _deleteBirthdayDocument(birthdayReference);
  }

  Future<void> deleteCurrentUserData() async {
    final user = authentication.currentUser;
    if (user == null) {
      throw StateError('No hay una sesión activa');
    }

    final userReference = firestore.collection('usuarios').doc(user.uid);
    final birthdaysCollection = userReference.collection('cumpleaños');
    while (true) {
      final birthdays = await birthdaysCollection.limit(450).get();
      if (birthdays.docs.isEmpty) break;
      for (final birthday in birthdays.docs) {
        await _deleteBirthdayDocument(birthday.reference);
      }
    }
    await userReference.delete();
  }

  Future<void> _deleteBirthdayDocument(
    DocumentReference<Map<String, dynamic>> birthdayReference,
  ) async {
    for (final collectionName in ['preferencias', 'regalos_pasados']) {
      await _deleteCollection(birthdayReference.collection(collectionName));
    }
    await birthdayReference.delete();
  }

  Future<void> _deleteCollection(
    CollectionReference<Map<String, dynamic>> collection,
  ) async {
    while (true) {
      final documents = await collection.limit(450).get();
      if (documents.docs.isEmpty) break;
      await _deleteCollectionDocuments(documents.docs);
    }
  }

  Future<List<String>> getBirthdayPreferences(String birthdayName) async {
    return _getBirthdayItems(birthdayName, 'preferencias', 'gusto');
  }

  Future<void> saveBirthdayPreferences(
    String birthdayName,
    List<String> preferences,
  ) async {
    await _saveBirthdayItems(
      birthdayName,
      'preferencias',
      'gusto',
      preferences,
    );
  }

  Future<List<String>> getBirthdayPastGifts(String birthdayName) async {
    return _getBirthdayItems(birthdayName, 'regalos_pasados', 'regalo');
  }

  Future<void> saveBirthdayPastGifts(
    String birthdayName,
    List<String> gifts,
  ) async {
    await _saveBirthdayItems(birthdayName, 'regalos_pasados', 'regalo', gifts);
  }

  Future<List<String>> _getBirthdayItems(
    String birthdayName,
    String collectionName,
    String fieldName,
  ) async {
    final uid = authentication.currentUser!.uid;
    final items = await firestore
        .collection('usuarios')
        .doc(uid)
        .collection('cumpleaños')
        .doc(birthdayName)
        .collection(collectionName)
        .get();

    return items.docs
        .map((document) => document.data()[fieldName])
        .whereType<String>()
        .toList();
  }

  Future<void> _saveBirthdayItems(
    String birthdayName,
    String collectionName,
    String fieldName,
    List<String> values,
  ) async {
    final uid = authentication.currentUser!.uid;
    final itemsCollection = firestore
        .collection('usuarios')
        .doc(uid)
        .collection('cumpleaños')
        .doc(birthdayName)
        .collection(collectionName);
    final existingItems = await itemsCollection.get();
    await _deleteCollectionDocuments(existingItems.docs);

    final items = values
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .toList();
    for (var offset = 0; offset < items.length; offset += 450) {
      final batch = firestore.batch();
      for (final value in items.skip(offset).take(450)) {
        batch.set(itemsCollection.doc(), {fieldName: value});
      }
      await batch.commit();
    }
  }

  Future<void> _deleteCollectionDocuments(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> documents,
  ) async {
    for (var offset = 0; offset < documents.length; offset += 450) {
      final batch = firestore.batch();
      for (final document in documents.skip(offset).take(450)) {
        batch.delete(document.reference);
      }
      await batch.commit();
    }
  }

  // Registrar/actualizar la fecha de última visita del usuario actual
  Future<void> updateLastVisit() async {
    final user = authentication.currentUser;
    if (user != null) {
      await firestore.collection('usuarios').doc(user.uid).set({
        'ultima_visita': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }
  }
}
