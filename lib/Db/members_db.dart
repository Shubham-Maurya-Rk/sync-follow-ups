import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:functions_management/Db/groups_db.dart';
import 'package:functions_management/Db/shared_preferences_db.dart';

class MembersDb {
  static const String collectionName = 'members';
  static final CollectionReference<Map<String, dynamic>> db = FirebaseFirestore
      .instance
      .collection(collectionName);
  static final User creator = FirebaseAuth.instance.currentUser!;

  static Future<Future<DocumentReference<Map<String, dynamic>>>> add({
    required String groupId,
    String? phone_number,
    String? username,
    bool admin = false,
  }) async {
    phone_number ??= SharedPreferencesDb.phoneNumber;
    username ??= SharedPreferencesDb.username;

    if (phone_number == null || username == null) {
      throw Exception('Username or phone number not found');
    }
    final Map<String, dynamic> data = {
      "groupId": groupId,
      "admin": admin,
      "name": username,
      "phone_number": phone_number,
      "description": "",
      "dob": null,
      "interest": 0,
      "createdBy": {
        "name": SharedPreferencesDb.username!,
        "phone_number": SharedPreferencesDb.phoneNumber!,
      },
      "status": "uncalled",
      "calling": false,
      "createdAt": DateTime.now(),
    };
    return db.add(data);
  }

  static Future<void> incrementTotalMembersInGroup({required String groupId}) {
    return FirebaseFirestore.instance.collection('groups').doc(groupId).update({
      "total_members": FieldValue.increment(1),
    });
  }

  static Stream<DocumentSnapshot<Map<String, dynamic>>> getGroupSnapshot({
    required String groupId,
  }) {
    {
      return FirebaseFirestore.instance
          .collection('groups')
          .doc(groupId)
          .snapshots();
    }
  }

  static Stream<DocumentSnapshot<Map<String, dynamic>>> getAdminSnapshot({
    required String adminDocId,
  }) {
    {
      return FirebaseFirestore.instance
          .collection('admins')
          .doc(adminDocId) // this is the doc ID for current admin-group pair
          .snapshots();
    }
  }

  static Future<Map<String, dynamic>?> getGroup({
    required String groupId,
  }) async {
    final groupDoc = await FirebaseFirestore.instance
        .collection('groups')
        .doc(groupId)
        .get();
    return groupDoc.data();
  }

  static Future<void> updateFavourite({
    required String adminDocId,
    required bool favourite,
  }) {
    return FirebaseFirestore.instance
        .collection('admins')
        .doc(adminDocId)
        .update({"favourite": favourite});
  }

  static Stream<QuerySnapshot<Object?>> getAllMembersSnapshot({
    required String groupId,
    required String filterBy,
    required String sortBy,
    required String showMembers,
  }) {
    Query query = FirebaseFirestore.instance
        .collection('members')
        .where('groupId', isEqualTo: groupId);
    // Filter by registered_by
    if (showMembers == 'My Members') {
      query = query.where(
        'createdBy.phone_number',
        isEqualTo: SharedPreferencesDb.phoneNumber,
      );
    }
    // Filter by status
    if (filterBy != 'All') {
      switch (filterBy) {
        case 'Not called':
          query = query.where('status', isEqualTo: 'uncalled');
          break;
        case 'Coming':
          query = query.where('status', isEqualTo: 'coming');
          break;
        case 'Not coming':
          query = query.where('status', isEqualTo: 'notcoming');
          break;
        case 'Not received':
          query = query.where('status', isEqualTo: 'notreceived');
          break;
        default:
          query = query.where('status', isEqualTo: 'uncalled');
      }
    }

    // Sort
    switch (sortBy) {
      case 'Name':
        query = query.orderBy('name');
        break;
      case 'Date':
        query = query.orderBy('createdAt', descending: true);
        break;
      case 'Star':
        query = query.orderBy('interest', descending: true);
        break;
    }

    return query.snapshots();
  }

  static Future<bool> memberExists(String groupId, String phone_number) async {
    return await FirebaseFirestore.instance
        .collection('members')
        .where('groupId', isEqualTo: groupId)
        .where('phone_number', isEqualTo: phone_number)
        .get()
        .then((value) => value.docs.isNotEmpty);
  }

  static Future<void> updateMember(
    String memberDocId,
    Map<String, dynamic> data,
  ) {
    return db.doc(memberDocId).update(data);
  }

  static Future<void> updateStatus(String memberDocId, String status) {
    return db.doc(memberDocId).update({"status": status});
  }

  static Future<void> makeAdmin(String adminDocId) {
    return db.doc(adminDocId).update({"admin": true});
  }

  static Future<void> removeAdmin(String adminDocId) {
    return db.doc(adminDocId).update({"admin": false});
  }

  static Future<void> deleteMember(String memberDocId) {
    return db.doc(memberDocId).delete();
  }

  static Future<void> decrementTotalMembersInGroup({required String groupId}) {
    return FirebaseFirestore.instance.collection('groups').doc(groupId).update({
      "total_members": FieldValue.increment(-1),
    });
  }

  static Future<void> delete(String groupId, String phone_number) async {
    return db
        .where('groupId', isEqualTo: groupId)
        .where('phone_number', isEqualTo: phone_number)
        .limit(1)
        .get()
        .then((snapshot) {
          if (snapshot.docs.isNotEmpty) {
            return snapshot.docs.first.reference.delete();
          }
        });
  }

  static Future<void> setStatusUncalledForGroup(String groupId) async {
    final firestore = FirebaseFirestore.instance;

    final querySnapshot = await db
        .where('groupId', isEqualTo: groupId)
        .where('status', isNotEqualTo: 'uncalled')
        .get();

    WriteBatch batch = firestore.batch();
    int counter = 0;

    for (var doc in querySnapshot.docs) {
      batch.update(doc.reference, {'status': 'uncalled'});

      counter++;

      // Commit every 500 writes (Firestore limit)
      if (counter % 500 == 0) {
        await batch.commit();
        batch = firestore.batch();
      }
    }

    if (counter % 500 != 0) {
      await batch.commit();
    }
    await GroupsDb.updateLastUpdated(groupId);
  }

  static Stream<QuerySnapshot<Map<String, dynamic>>> getGroupMembersById(
    String groupId,
  ) {
    return db.where('groupId', isEqualTo: groupId).snapshots();
  }

  static Future<void> deleteAllMembersWithGroupId(String groupId) async {
    final querySnapshot = await db.where('groupId', isEqualTo: groupId).get();
    WriteBatch batch = FirebaseFirestore.instance.batch();

    for (var doc in querySnapshot.docs) {
      batch.delete(doc.reference);
    }

    await batch.commit();
  }

  static Future<void> markCallingTrue(String memberDocId) {
    return db.doc(memberDocId).update({"calling": true});
  }

  static Future<void> markCallingFalse(String memberDocId) {
    return db.doc(memberDocId).update({"calling": false});
  }
}
