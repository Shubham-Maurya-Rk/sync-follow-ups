import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'dart:typed_data';
import 'dart:io';
import 'package:functions_management/Db/members_db.dart';

void showUploadingDialog(BuildContext context) {
  showDialog(
    context: context,
    barrierDismissible: false, // prevent user from closing it
    builder: (_) => AlertDialog(
      title: Text("Uploading"),
      backgroundColor: Colors.white,
      content: Row(
        children: [
          CircularProgressIndicator(),
          SizedBox(width: 20),
          Expanded(child: Text("Importing contacts from CSV...")),
        ],
      ),
    ),
  );
}

Future<void> importExcelToFirestore(
  BuildContext context,
  String groupId,
) async {
  try {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv'],
    );
    showUploadingDialog(context);

    if (result == null || result.files.single.path == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('❌ No CSV file selected')));
      return;
    }

    final file = File(result.files.single.path!);
    if (!await file.exists()) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('❌ File not found')));
      return;
    }

    final lines = await file.readAsLines();
    if (lines.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('❌ CSV must have at least 1 data row')),
      );
      return;
    }

    // ✅ Validate header row
    final headers = lines[0]
        .split(',')
        .map((e) => e.trim().toLowerCase())
        .toList();
    if (!headers.contains("name") || !headers.contains("phone_number")) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ CSV must contain "name" and "phone_number" columns'),
        ),
      );
      return;
    }

    final int nameIndex = headers.indexOf("name");
    final int phoneIndex = headers.indexOf("phone_number");

    final membersRef = MembersDb.db;
    final Set<String> addedPhones = {};
    int successCount = 0;
    int skippedCount = 0;
    int failedCount = 0;

    for (int i = 1; i < lines.length; i++) {
      try {
        final cells = lines[i].split(',');

        if (cells.length <= phoneIndex || cells.length <= nameIndex) {
          print("⚠️ Row $i is malformed: ${lines[i]}");
          failedCount++;
          continue;
        }

        final name = cells[nameIndex].trim();
        final phone = cells[phoneIndex].trim();

        if (name.isEmpty || phone.isEmpty) {
          print("⚠️ Skipping empty values at row $i");
          skippedCount++;
          continue;
        }

        final isValidPhone = RegExp(r'^[6-9]\d{9}$').hasMatch(phone);
        if (!isValidPhone) {
          print("⚠️ Invalid phone number at row $i: $phone");
          failedCount++;
          continue;
        }

        if (addedPhones.contains(phone)) {
          print("⚠️ Duplicate in file, skipping: $phone");
          skippedCount++;
          continue;
        }

        var existing = await membersRef
            .where('groupId', isEqualTo: groupId)
            .where('phone_number', isEqualTo: phone)
            .limit(1)
            .get();

        if (existing.docs.isEmpty) {
          await MembersDb.add(
            groupId: groupId,
            username: name,
            phone_number: phone,
          );
          MembersDb.incrementTotalMembersInGroup(groupId: groupId);
          addedPhones.add(phone);
          successCount++;
          print("✅ Added: $name - $phone");
        } else {
          print("⚠️ Already exists in Firestore: $phone");
          skippedCount++;
        }
      } catch (e) {
        print("❌ Error processing row $i: $e");
        failedCount++;
      }
    }

    // ✅ Show summary in Snackbar

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          "✅ Import finished — Success: $successCount | Skipped: $skippedCount | Failed: $failedCount",
        ),
      ),
    );
  } catch (e) {
    print("❌ Unexpected error: $e");
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('❌ Unexpected error during import')));
  } finally {
    Navigator.of(context).pop();
  }
}
