import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:functions_management/Add/add.dart';
import 'package:functions_management/Db/members_db.dart';
import 'package:functions_management/utils/theme_colors.dart';

class MarkAttendance extends StatefulWidget {
  const MarkAttendance({required this.groupId, super.key});
  final String groupId;

  @override
  State<MarkAttendance> createState() => _MarkAttendanceState();
}

class _MarkAttendanceState extends State<MarkAttendance> {
  Map<String, bool> checkedStatus = {}; // key = memberId
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: Icon(Icons.arrow_back_ios_rounded, size: 22),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Mark Attendance",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            Text(
              widget.groupId,
              style: TextStyle(
                height: .9,
                fontSize: 12,
                fontWeight: FontWeight.normal,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            iconSize: 22,
            icon: Icon(Icons.copy, color: Colors.white),
            onPressed: () {
              final selected = checkedStatus.entries
                  .where((entry) => entry.value)
                  .map((entry) => entry.key)
                  .toSet();

              if (selected.isEmpty) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text('No members selected')));
                return;
              }
              final _copyArr = _members.where(
                (member) => selected.contains(member['id']),
              );
              final copiedText =
                  _copyArr
                      .map(
                        (member) =>
                            '${member['phone_number']} | ${member['name']}',
                      )
                      .join('\n') +
                  '\n\nTotal: ${_copyArr.length}';

              Clipboard.setData(ClipboardData(text: copiedText));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Copied ${_copyArr.length} members')),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              decoration: InputDecoration(
                labelText: 'Search',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value.toLowerCase();
                });
              },
            ),
          ),
          Expanded(
            child: StreamBuilder(
              stream: MembersDb.getGroupMembersById(widget.groupId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(child: CircularProgressIndicator());
                } else if (snapshot.hasError) {
                  return Center(child: Text("Error: ${snapshot.error}"));
                }

                final docs = snapshot.data!.docs;

                // Parse and filter
                _members = docs
                    .map(
                      (doc) => {
                        'id': doc.id,
                        'name': doc['name'],
                        'phone_number': doc['phone_number'],
                      },
                    )
                    .where((member) {
                      final name = member['name'].toString().toLowerCase();
                      final phone = member['phone_number'].toString();
                      return name.contains(_searchQuery) ||
                          phone.contains(_searchQuery);
                    })
                    .toList();

                return ListView.builder(
                  itemCount: _members.length,
                  itemBuilder: (context, index) {
                    final member = _members[index];
                    final memberId = member['id'];

                    return ListTile(
                      title: Text(member['name']),
                      subtitle: Text("+91 ${member['phone_number']}"),
                      trailing: Checkbox(
                        value: checkedStatus[memberId] ?? false,
                        onChanged: (value) {
                          setState(() {
                            checkedStatus[memberId] = value!;
                          });
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        shape: CircleBorder(),
        backgroundColor: kPrimaryColor,
        child: Icon(Icons.add, color: Colors.white),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AddScreen(groupId: widget.groupId),
            ),
          );
        },
      ),
    );
  }

  List<Map<String, dynamic>> _members = []; // stored for copy use
}
