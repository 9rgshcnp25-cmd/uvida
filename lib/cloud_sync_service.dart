import 'package:cloud_firestore/cloud_firestore.dart';

/// Firestore data for a single authenticated account. Every read and write is
/// rooted below usuarios/{uid}; the matching Firestore rules enforce ownership.
class UvidaCloudSync {
  UvidaCloudSync(String uid)
      : _user = FirebaseFirestore.instance.collection('usuarios').doc(uid);

  final DocumentReference<Map<String, dynamic>> _user;

  CollectionReference<Map<String, dynamic>> _records(String collection) =>
      _user.collection(collection);

  Stream<QuerySnapshot<Map<String, dynamic>>> watchRecords(String collection) =>
      _records(collection).snapshots();

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchProfile() =>
      _user.collection('perfil').doc('datos').snapshots();
  /// Reads the previous whole-document schema so records can be imported.
  Future<Map<String, dynamic>?> readLegacyRootData() async {
    final snapshot = await _user.get();
    return snapshot.data();
  }

  Future<void> saveRecord(
    String collection,
    String id,
    Map<String, dynamic> data,
  ) {
    return _records(collection).doc(id).set(
      <String, dynamic>{
        ...data,
        'id': id,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  Future<void> deleteRecord(String collection, String id) =>
      _records(collection).doc(id).delete();

  Future<void> saveProfile(Map<String, dynamic> data) =>
      _user.collection('perfil').doc('datos').set(
        <String, dynamic>{
          ...data,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

  /// Seeds profile data only when the account has no profile document yet.
  /// Uses get-then-set (instead of a transaction) for better compatibility with
  /// the Firestore Windows desktop SDK.
  Future<void> seedProfileIfMissing(Map<String, dynamic> data) async {
    final ref = _user.collection('perfil').doc('datos');
    final oldRoot = (await _user.get()).data() ?? <String, dynamic>{};
    final seed = <String, dynamic>{...data};
    if ((seed['nombre'] == null || seed['nombre'] == 'Bienvenido') && oldRoot['nombre'] != null) seed['nombre'] = oldRoot['nombre'];
    if ((seed['emergencia'] == null || seed['emergencia'] == '911') && oldRoot['emergencia'] != null) seed['emergencia'] = oldRoot['emergencia'];
    if ((seed['correo'] == null || seed['correo'] == '') && oldRoot['correo'] != null) seed['correo'] = oldRoot['correo'];
    final snapshot = await ref.get();
    if (!snapshot.exists) {
      await ref.set(<String, dynamic>{...seed, 'updatedAt': FieldValue.serverTimestamp()});
    }
  }
  /// Imports this installation's legacy preferences once. Each legacy record
  /// has a deterministic document ID; missing documents are created only, so
  /// retrying after interruption cannot duplicate or overwrite edits.
  Future<bool> hasLegacyMigrationCompleted(String installationId) async {
    final marker = _user.collection('syncMetadata').doc('legacy_$installationId');
    return (await marker.get()).exists;
  }
  Future<bool> migrateLegacyData({
    required String installationId,
    required Map<String, List<Map<String, dynamic>>> records,
    required Map<String, dynamic> profile,
  }) async {
    final marker = _user.collection('syncMetadata').doc('legacy_$installationId');
    if ((await marker.get()).exists) return false;

    for (final entry in records.entries) {
      final orderedRecords = entry.value.reversed;
      for (final data in orderedRecords) {
        final id = data['id']?.toString() ?? '';
        if (id.isEmpty) continue;
        final ref = _records(entry.key).doc(id);
        final snapshot = await ref.get();
        if (!snapshot.exists) {
          await ref.set(<String, dynamic>{
            ...data,
            'id': id,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      }
    }

    await seedProfileIfMissing(profile);
    final legacyRoot = await _user.get();
    if (legacyRoot.exists) {
      await _user.update(<String, dynamic>{
        'glicemias': FieldValue.delete(),
        'presiones': FieldValue.delete(),
        'medicamentos': FieldValue.delete(),
        'movimientos': FieldValue.delete(),
        'compras': FieldValue.delete(),
        'citas': FieldValue.delete(),
        'insulina': FieldValue.delete(),
      });
    }
    await marker.set(<String, dynamic>{
      'schemaVersion': 1,
      'migratedAt': FieldValue.serverTimestamp(),
    });
    return true;
  }

  /// Elimina TODOS los datos Firestore del usuario autenticado (solo su UID).
  /// No toca otros usuarios. Lanza error si no puede completar la eliminación.
  Future<void> deleteAllUserData() async {
    const collections = <String>[
      'glicemias',
      'presiones',
      'medicamentos',
      'movimientos',
      'compras',
      'citas',
      'insulina',
      'syncMetadata',
      'perfil',
    ];
    for (final name in collections) {
      final snap = await _records(name).get();
      final docs = snap.docs;
      for (var i = 0; i < docs.length; i += 400) {
        final batch = FirebaseFirestore.instance.batch();
        final end = (i + 400 < docs.length) ? i + 400 : docs.length;
        for (var j = i; j < end; j++) {
          batch.delete(docs[j].reference);
        }
        await batch.commit();
      }
    }
    final root = await _user.get();
    if (root.exists) {
      await _user.delete();
    }
  }
}
