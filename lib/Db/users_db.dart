import 'package:cloud_firestore/cloud_firestore.dart';

class UsersDb {
  static final String collectionName = 'users';
  static final CollectionReference<Map<String, dynamic>> usersDb =
      FirebaseFirestore.instance.collection(collectionName);

  static Future<DocumentReference<Map<String, dynamic>>> add({
    required String name,
    required String phone_number,
    required String email,
  }) {
    return usersDb.add({
      "username": name,
      "phone_number": phone_number,
      "email": email,
    });
  }

  static Future<DocumentSnapshot<Map<String, dynamic>>?> getUserByEmail(
    String email,
  ) {
    return usersDb.where('email', isEqualTo: email).limit(1).get().then((
      value,
    ) {
      if (value.docs.isNotEmpty) {
        return value.docs.first;
      }
      return null;
    });
  }
}
