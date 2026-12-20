import 'package:cloud_firestore/cloud_firestore.dart';

class AppVersionService {
  static const currentVersion = '0.0.0';
  static const _collectionName = 'last_version';
  static const _documentId = 'last_version';

  final FirebaseFirestore _firestore;

  AppVersionService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  Future<String?> getLatestVersion() async {
    final document = await _firestore
        .collection(_collectionName)
        .doc(_documentId)
        .get(const GetOptions(source: Source.server));

    final version = document.data()?['id'];
    if (version is String && version.trim().isNotEmpty) {
      return version.trim();
    }

    throw StateError(
      'No se encontró un campo id válido en '
      '$_collectionName/$_documentId de Firestore.',
    );
  }
}
