import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:functions_management/Db/admins_db.dart';
import 'package:functions_management/Db/members_db.dart';
import 'package:functions_management/Db/shared_preferences_db.dart';

class GroupsDb {
  static const String collectionName = "groups";
  static final CollectionReference<Map<String, dynamic>> db = FirebaseFirestore
      .instance
      .collection(collectionName);
  static final String creator = FirebaseAuth.instance.currentUser!.uid;

  static Future<DocumentReference<Map<String, dynamic>>> add(
    String name,
    String description,
  ) {
    return db.add({
      "name": name,
      "total_members": 1,
      "description": description,
      "createdAt": DateTime.now(),
      "createdBy": creator,
      "last_updated": DateTime.now(),
    });
  }

  static Stream<List<Map<String, dynamic>>> getAllSnapshot() {
    final adminStream = FirebaseFirestore.instance
        .collection('admins')
        .where('phone_number', isEqualTo: SharedPreferencesDb.phoneNumber)
        .orderBy('lastSeen', descending: true)
        .snapshots();
    print(SharedPreferencesDb.phoneNumber);
    return adminStream.asyncMap((adminSnap) async {
      final results = <Map<String, dynamic>>[];

      for (final doc in adminSnap.docs) {
        final groupId = doc['groupId'];
        final favourite = doc['favourite'] ?? false;

        // Fetch corresponding group details
        final groupDoc = await FirebaseFirestore.instance
            .collection('groups')
            .doc(groupId)
            .get();

        final group = groupDoc.data();
        if (group == null) continue;

        results.add({
          "adminDocId": doc.id,
          'groupId': groupId,
          'name': group['name'],
          'description': group['description'],
          'favourite': favourite,
          'total_members': group['total_members'] ?? 0,
        });
      }
      return results;
    });
  }

  static Future<void> update(String groupId, Map<String, dynamic> data) {
    return db.doc(groupId).update(data);
  }

  static Future<void> exitGroup(String groupId, String adminId) async {
    String phone_number = SharedPreferencesDb.phoneNumber!;
    await AdminsDb.delete(groupId, phone_number);
    final bool adminExists = await AdminsDb.adminExists(groupId);
    if (!adminExists) {
      await db.doc(groupId).delete();
      await MembersDb.deleteAllMembersWithGroupId(groupId);
    } else {
      await MembersDb.delete(groupId, phone_number);
      await MembersDb.decrementTotalMembersInGroup(groupId: groupId);
    }
  }

  static Future<void> updateLastUpdated(String groupId) {
    return db.doc(groupId).update({'last_updated': DateTime.now()});
  }
}
