// lib/utils/copy_utils.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

void copyMembersToClipboard({
  required List<QueryDocumentSnapshot> items,
  required BuildContext context,
}) {
  if (items.isEmpty) return;

  try {
    final nameWidth = 25;
    final phoneWidth = 12;

    final text =
        items
            .map((doc) {
              final data = doc.data() as Map<String, dynamic>;
              final name = '${data['name'] ?? ''}'.padRight(nameWidth);
              final phone = '${data['phone_number'] ?? ''}'.padRight(
                phoneWidth,
              );
              return '$phone | $name';
            })
            .join('\n') +
        '\n\nTotal: ${items.length}';

    Clipboard.setData(ClipboardData(text: text));

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("Copied ${items.length} members"),
        backgroundColor: Colors.green,
      ),
    );
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("Failed to copy members: $e"),
        backgroundColor: Colors.red,
      ),
    );
  }
}
