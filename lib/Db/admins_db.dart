import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:functions_management/Db/shared_preferences_db.dart';

class AdminsDb {
  static final CollectionReference<Map<String, dynamic>> adminsDb =
      FirebaseFirestore.instance.collection('admins');
  static Future<Future<DocumentReference<Map<String, dynamic>>>> add(
    String groupId, {
    String? phone_number,
  }) async {
    phone_number ??= SharedPreferencesDb.phoneNumber!;
    return adminsDb.add({
      'phone_number': phone_number,
      'groupId': groupId,
      'lastSeen': DateTime.now(),
      'favourite': false,
    });
  }

  static Future<void> delete(String groupId, String phone_number) async {
    final querySnapshot = await adminsDb
        .where('groupId', isEqualTo: groupId)
        .where('phone_number', isEqualTo: phone_number)
        .limit(1)
        .get();

    if (querySnapshot.docs.isNotEmpty) {
      await querySnapshot.docs.first.reference.delete();
    }
  }

  static Future<void> updateLastSeen(String docId) async {
    await adminsDb.doc(docId).update({'lastSeen': DateTime.now()});
  }

  static Future<bool> adminExists(String groupId) async {
    final querySnapshot = await adminsDb
        .where('groupId', isEqualTo: groupId)
        .limit(1)
        .get();

    return querySnapshot.docs.isNotEmpty;
  }
}
