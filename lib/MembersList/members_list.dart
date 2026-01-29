import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:functions_management/Db/admins_db.dart';
import 'package:functions_management/Db/groups_db.dart';
import 'package:functions_management/Db/members_db.dart';
import 'package:functions_management/Db/shared_preferences_db.dart';
import 'package:functions_management/GroupAction/group_action.dart';
import 'package:functions_management/Add/add.dart';
import 'package:functions_management/MarkAttendance/mark_attendance.dart';
import 'package:functions_management/MemberDetails/member_details.dart';
import 'package:functions_management/MembersList/copy_to_clipboard.dart';
import 'package:functions_management/MembersList/status_popupmenu_item.dart';
import 'package:functions_management/utils/add_by_excel.dart';
import 'package:functions_management/utils/body.dart';
import 'package:functions_management/utils/functions.dart';
import 'package:functions_management/utils/theme_colors.dart';
import 'package:functions_management/MembersList/whatsapp_textfield.dart';
import 'package:google_fonts/google_fonts.dart';

class MembersList extends StatefulWidget {
  const MembersList({Key? key, required this.groupId, required this.adminDocId})
    : super(key: key);
  final String groupId, adminDocId;

  @override
  State<MembersList> createState() => _MembersListState();
}

class _MembersListState extends State<MembersList> {
  List<QueryDocumentSnapshot> _cachedItems = [];
  bool _showSearch = false, _updateLastSeen = false;
  String _filterValue = "All",
      _sortValue = "Name",
      _showValue = "All Members",
      _callingMemberId = "",
      _searchText = "";
  String? _expandedId;
  final TextEditingController _whatsappController = TextEditingController();
  late Stream<QuerySnapshot<Object?>> _membersStream;

  void _updateStream() {
    setState(() {
      _membersStream = MembersDb.getAllMembersSnapshot(
        groupId: widget.groupId,
        filterBy: _filterValue,
        sortBy: _sortValue,
        showMembers: _showValue,
      );
    });
  }

  void _toggleSearch() {
    setState(() {
      _showSearch = !_showSearch;
    });
  }

  @override
  void initState() {
    super.initState();
    _membersStream = MembersDb.getAllMembersSnapshot(
      groupId: widget.groupId,
      filterBy: _filterValue,
      sortBy: _sortValue,
      showMembers: _showValue,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: InkWell(
          onTap: () => Navigator.pop(context),
          child: Row(
            mainAxisSize: MainAxisSize.min, // Prevents full width stretch
            children: [
              const SizedBox(width: 6), // Spacing from left edge
              const Icon(Icons.arrow_back_ios, size: 18),
              CircleAvatar(
                radius: 16,
                backgroundColor: getRandomColor(
                  widget.groupId,
                ), // if you prefer a colored icon avatar
                child: Icon(Icons.group, size: 18, color: Colors.white),
              ),
            ],
          ),
        ),
        title: _showSearch
            ? AnimatedContainer(
                duration: Duration(milliseconds: 300),
                width: 250,
                child: TextField(
                  cursorColor: Colors.white,
                  cursorHeight: 21,
                  autofocus: true,
                  style: TextStyle(color: Colors.white, fontSize: 20),
                  decoration: InputDecoration(
                    hintText: 'Search...',
                    hintStyle: TextStyle(color: Colors.white),
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(horizontal: 10),
                    border: OutlineInputBorder(
                      borderSide: BorderSide.none,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onChanged: (value) {
                    // handle search here
                    setState(() {
                      _searchText = value;
                    });
                  },
                ),
              )
            : StreamBuilder(
                stream: MembersDb.getGroupSnapshot(groupId: widget.groupId),
                builder: (context, snapshot) {
                  if (!snapshot.hasData || snapshot.data?.data() == null) {
                    return Text('Loading...');
                  }
                  final group = snapshot.data!.data() as Map<String, dynamic>;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        group!['name'],
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                      Text(
                        group!['description'],
                        style: TextStyle(
                          height: .9,
                          fontSize: 12,
                          fontWeight: FontWeight.normal,
                        ),
                      ),
                    ],
                  );
                },
              ),
        titleTextStyle: TextStyle(
          fontWeight: FontWeight.normal,
          fontFamily: GoogleFonts.rokkitt().fontFamily,
        ),
        actions: [
          IconButton(
            icon: Icon(_showSearch ? Icons.close : Icons.search),
            onPressed: _toggleSearch,
          ),
          StreamBuilder(
            stream: MembersDb.getAdminSnapshot(adminDocId: widget.adminDocId),
            builder: (context, snapshot) {
              if (!snapshot.hasData || snapshot.data?.data() == null) {
                print(snapshot);
                return IconButton(
                  onPressed: null,
                  icon: Icon(Icons.star_border),
                );
              }

              final data = snapshot.data!.data() as Map<String, dynamic>;
              final isFavourite = data['favourite'] == true;
              return IconButton(
                icon: Icon(
                  isFavourite ? Icons.star : Icons.star_border,
                  color: isFavourite ? Colors.amber : Colors.white,
                ),
                onPressed: () async {
                  try {
                    await MembersDb.updateFavourite(
                      adminDocId: widget.adminDocId,
                      favourite: !isFavourite,
                    );
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Failed to update favourite: $e'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                },
              );
            },
          ),
          PopupMenuButton<String>(
            color: kSurfaceColor,
            onSelected: (value) async {
              if (value == 'Edit') {
                final Map<String, dynamic>? group = await MembersDb.getGroup(
                  groupId: widget.groupId,
                );
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => GroupAction(
                      isEditing: true,
                      group: group!,
                      groupId: widget.groupId,
                    ),
                  ),
                );
              } else if (value == 'Exit') {
                try {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      backgroundColor: kSurfaceColor,
                      title: Text('Confirm exit'),
                      content: Text(
                        'Are you sure you want to exit this group?',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: Text('Cancel'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: Text('Exit'),
                        ),
                      ],
                    ),
                  );
                  if (confirmed != true) return;
                  await GroupsDb.exitGroup(widget.groupId, widget.adminDocId);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Exited group successfully!'),
                      backgroundColor: Colors.green,
                    ),
                  );
                  Navigator.pop(context);
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Failed to exit group: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              } else if (value == 'Markuncalled') {
                try {
                  await MembersDb.setStatusUncalledForGroup(widget.groupId);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'All members marked as uncalled successfully!',
                      ),
                      backgroundColor: Colors.green,
                    ),
                  );
                } catch (e) {
                  print(e);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Failed to mark members as uncalled: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              } else if (value == 'Markattendance') {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        MarkAttendance(groupId: widget.groupId),
                  ),
                );
              }
            },
            itemBuilder: (context) {
              return [
                PopupMenuItem(
                  value: 'Markuncalled',
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Icon(
                        Icons.phone_disabled,
                        size: 20,
                        color: Colors.orange,
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ' Mark All Uncalled',
                            style: TextStyle(color: Colors.orange),
                          ),
                          StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                            stream: MembersDb.getGroupSnapshot(
                              groupId: widget.groupId,
                            ),
                            builder: (context, snapshot) {
                              if (snapshot.connectionState ==
                                  ConnectionState.waiting) {
                                return Text(
                                  "  Loading...",
                                  style: TextStyle(
                                    color: Colors.grey[500],
                                    fontSize: 12,
                                    height: 0.6,
                                  ),
                                );
                              }

                              if (snapshot.hasError) {
                                return Text(
                                  "  Error loading date",
                                  style: TextStyle(
                                    color: Colors.red,
                                    fontSize: 12,
                                    height: 0.6,
                                  ),
                                );
                              }

                              if (!snapshot.hasData ||
                                  snapshot.data == null ||
                                  !snapshot.data!.exists) {
                                return Text(
                                  "  Last updated: N/A",
                                  style: TextStyle(
                                    color: Colors.grey[500],
                                    fontSize: 12,
                                    height: 0.6,
                                  ),
                                );
                              }

                              final data = snapshot.data!.data();
                              final Timestamp? lastUpdatedTimestamp =
                                  data?['last_updated'];

                              if (lastUpdatedTimestamp == null) {
                                return Text(
                                  "  Last updated: N/A",
                                  style: TextStyle(
                                    color: Colors.grey[500],
                                    fontSize: 12,
                                    height: 0.6,
                                  ),
                                );
                              }

                              final DateTime lastUpdatedDateTime =
                                  lastUpdatedTimestamp.toDate();
                              final formattedDate = DateFormat(
                                'dd/MM/yy hh:mm a',
                              ).format(lastUpdatedDateTime);

                              return Text(
                                "  Updated: $formattedDate",
                                style: TextStyle(
                                  color: Colors.grey[400],
                                  fontSize: 12,
                                  height: 0.6,
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'Markattendance',
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Icon(
                        Icons.how_to_reg,
                        size: 20,
                        color: Colors.blueAccent,
                      ),
                      Text(
                        ' Mark Attendance',
                        style: TextStyle(color: Colors.blueAccent),
                      ),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'Edit',
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Icon(Icons.edit, size: 20, color: Colors.green),
                      Text(
                        ' Edit Group',
                        style: TextStyle(color: Colors.green),
                      ),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'Exit',
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Icon(
                        Icons.exit_to_app_outlined,
                        size: 20,
                        color: Colors.red,
                      ),
                      Text(' Exit Group', style: TextStyle(color: Colors.red)),
                    ],
                  ),
                ),
              ];
            },
          ),
        ],
      ),
      body: Body(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              WhatsAppStyleTextField(controller: _whatsappController),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      Tooltip(
                        message: 'Copy',
                        waitDuration: Duration(milliseconds: 300),
                        child: IconButton(
                          icon: Icon(
                            Icons.copy,
                            color: Colors.blueGrey,
                            size: 20,
                          ),
                          onPressed: () {
                            copyMembersToClipboard(
                              items: _cachedItems,
                              context: context,
                            );
                          },
                          padding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          constraints: BoxConstraints(),
                          splashRadius: 20,
                          style: IconButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            side: BorderSide(
                              color: Colors.teal[300]!,
                              width: 1.2,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 8),
                      Tooltip(
                        message: 'Import data from csv file',
                        waitDuration: Duration(milliseconds: 300),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: 32,
                          ), // match IconButton height
                          child: TextButton.icon(
                            onPressed: () async {
                              await importExcelToFirestore(
                                context,
                                widget.groupId,
                              );
                            },
                            icon: Icon(
                              Icons.file_download_outlined,
                              color: Colors.blueGrey,
                              size: 20,
                            ),
                            label: Text(
                              "csv",
                              style: TextStyle(
                                color: Colors.black,
                                fontSize: 15,
                                height: 1.0, // aligns vertically like icon
                              ),
                            ),
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              minimumSize: Size(
                                0,
                                0,
                              ), // remove default button sizing
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              side: BorderSide(color: Colors.teal, width: 1.2),
                              splashFactory: InkRipple.splashFactory,
                              visualDensity: VisualDensity.compact,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 8),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ), // reduced padding
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.teal, width: 1.2),
                          borderRadius: BorderRadius.circular(10),
                          color: Colors.transparent,
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _filterValue,
                            isDense: true, // reduces vertical space
                            hint: Text(
                              'Filter by',
                              style: TextStyle(
                                fontFamily: GoogleFonts.rokkitt().fontFamily,
                                color: Colors.grey[600],
                                fontWeight: FontWeight.w500,
                                fontSize: 13, // smaller font
                              ),
                            ),
                            icon: Icon(
                              Icons.arrow_drop_down,
                              color: Colors.teal,
                              size: 20,
                            ),
                            borderRadius: BorderRadius.circular(12),
                            dropdownColor: Colors.white,
                            style: TextStyle(
                              fontFamily: GoogleFonts.rokkitt().fontFamily,
                              color: Colors.black,
                              fontSize: 13,
                            ),
                            onChanged: (String? newValue) {
                              if (newValue != 'Filter by') {
                                setState(() {
                                  _filterValue = newValue!;
                                  _updateStream();
                                });
                              }
                            },
                            items:
                                <String>[
                                  'Filter by',
                                  'All',
                                  'Uncalled',
                                  'Coming',
                                  'Not coming',
                                  'Not received',
                                ].map((String value) {
                                  return DropdownMenuItem<String>(
                                    value: value,
                                    enabled: value != 'Filter by',
                                    child: Text(
                                      value,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: value == 'Filter by'
                                            ? Colors.grey
                                            : Colors.black,
                                        fontWeight: value == 'Filter by'
                                            ? FontWeight.bold
                                            : FontWeight.normal,
                                      ),
                                    ),
                                  );
                                }).toList(),
                          ),
                        ),
                      ),
                      SizedBox(width: 8),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ), // reduced padding
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.teal, width: 1.2),
                          borderRadius: BorderRadius.circular(10),
                          color: Colors.transparent,
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _sortValue,
                            isDense: true, // reduces vertical space
                            hint: Text(
                              'Sort by',
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontWeight: FontWeight.w500,
                                fontSize: 13, // smaller font
                              ),
                            ),
                            icon: Icon(
                              Icons.arrow_drop_down,
                              color: Colors.teal,
                              size: 20,
                            ),
                            borderRadius: BorderRadius.circular(12),
                            dropdownColor: Colors.white,
                            style: TextStyle(
                              fontFamily: GoogleFonts.rokkitt().fontFamily,
                              color: Colors.black,
                              fontSize: 13,
                            ),
                            onChanged: (String? newValue) {
                              if (newValue != 'Sort by') {
                                setState(() {
                                  _sortValue = newValue!;
                                });
                                _updateStream();
                              }
                            },
                            items: <String>['Sort by', 'Date', 'Name', 'Star']
                                .map((String value) {
                                  return DropdownMenuItem<String>(
                                    value: value,
                                    enabled: value != 'Sort by',
                                    child: Text(
                                      value,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: value == 'Sort by'
                                            ? Colors.grey
                                            : Colors.black,
                                        fontWeight: value == 'Sort by'
                                            ? FontWeight.bold
                                            : FontWeight.normal,
                                      ),
                                    ),
                                  );
                                })
                                .toList(),
                          ),
                        ),
                      ),
                      SizedBox(width: 8),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ), // reduced padding
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.teal, width: 1.2),
                          borderRadius: BorderRadius.circular(10),
                          color: Colors.transparent,
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _showValue,
                            isDense: true, // reduces vertical space
                            hint: Text(
                              'All Members',
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontWeight: FontWeight.w500,
                                fontSize: 13, // smaller font
                              ),
                            ),
                            icon: Icon(
                              Icons.arrow_drop_down,
                              color: Colors.teal,
                              size: 20,
                            ),
                            borderRadius: BorderRadius.circular(12),
                            dropdownColor: Colors.white,
                            style: TextStyle(
                              fontFamily: GoogleFonts.rokkitt().fontFamily,
                              color: Colors.black,
                              fontSize: 13,
                            ),
                            onChanged: (String? newValue) {
                              setState(() {
                                _showValue = newValue!;
                              });
                              _updateStream();
                            },
                            items: <String>['All Members', 'My Members'].map((
                              String value,
                            ) {
                              return DropdownMenuItem<String>(
                                value: value,
                                child: Text(
                                  value,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.black,
                                    fontWeight: FontWeight.normal,
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              StreamBuilder<QuerySnapshot>(
                stream: _membersStream,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Center(child: CircularProgressIndicator());
                  } else if (snapshot.hasError) {
                    return Center(child: Text("Error: ${snapshot.error}"));
                  } else if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return Center(child: Text("No members found"));
                  }

                  // final items = snapshot.data!.docs;
                  List<QueryDocumentSnapshot> items = snapshot.data!.docs;
                  items = items.where((doc) {
                    final name = doc['name'].toString().toLowerCase();
                    final phone = doc['phone_number'].toString();
                    final searchLower = _searchText.toLowerCase();
                    return name.contains(searchLower) ||
                        phone.contains(searchLower);
                  }).toList();
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    final isDifferent =
                        _cachedItems.length != items.length ||
                        !_cachedItems.asMap().entries.every((entry) {
                          return entry.value.id == items[entry.key].id;
                        });

                    if (mounted && isDifferent) {
                      setState(() {
                        _cachedItems = List.from(items);
                      });
                    }
                  });
                  return ListView.builder(
                    shrinkWrap: true,
                    physics: NeverScrollableScrollPhysics(),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final doc = items[index];
                      final item = doc.data() as Map<String, dynamic>;
                      final isExpanded = _expandedId == doc.id;

                      return Column(
                        children: [
                          InkWell(
                            onTap:
                                item['phone_number'] ==
                                    SharedPreferencesDb.phoneNumber
                                ? null
                                : () {
                                    setState(() {
                                      _expandedId = isExpanded ? null : doc.id;
                                    });
                                  },
                            child: ListTile(
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              title: Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 4,
                                children: [
                                  Text(
                                    item['name'],
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  item['admin']
                                      ? Container(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.green[100],
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                          ),
                                          child: Text(
                                            "Admin",
                                            style: TextStyle(
                                              fontSize: 10,
                                              color: Colors.green,
                                            ),
                                          ),
                                        )
                                      : Container(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.orange,
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                          ),
                                          child: Wrap(
                                            crossAxisAlignment:
                                                WrapCrossAlignment.center,
                                            children: [
                                              Text(
                                                item['interest'].toString(),
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  color: Colors.white,
                                                ),
                                              ),
                                              Icon(
                                                Icons.star,
                                                color: Colors.white,
                                                size: 10,
                                              ),
                                            ],
                                          ),
                                        ),
                                ],
                              ),
                              subtitle: Text("+91 ${item['phone_number']}"),
                              trailing: Wrap(
                                crossAxisAlignment: WrapCrossAlignment.end,
                                children: [
                                  Material(
                                    color: Colors.transparent,
                                    shape: CircleBorder(),
                                    child: InkWell(
                                      customBorder: CircleBorder(),
                                      onTap:
                                          _callingMemberId == "" ||
                                              (!item['calling'])
                                          ? () async {
                                              setState(() {
                                                _callingMemberId = doc.id;
                                              });
                                              if (_updateLastSeen == false) {
                                                await AdminsDb.updateLastSeen(
                                                  widget.adminDocId,
                                                );
                                                _updateLastSeen = true;
                                              }
                                              makeDirectCall(
                                                context,
                                                doc.id,
                                                item['phone_number'],
                                                (id) => setState(() {
                                                  _callingMemberId = id;
                                                }),
                                              );
                                            }
                                          : null,
                                      child: Container(
                                        padding: EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            width: 1,
                                            color: Colors.grey[400]!,
                                          ),
                                        ),
                                        child: Icon(
                                          _callingMemberId == doc.id ||
                                                  item['calling']
                                              ? Icons.phone_in_talk_rounded
                                              : Icons.call,
                                          size: 20,
                                          color: _callingMemberId == doc.id
                                              ? Colors.green
                                              : Colors.blueAccent,
                                        ),
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  PopupMenuButton<String>(
                                    color: kSurfaceColor,
                                    borderRadius: BorderRadius.all(
                                      Radius.circular(30),
                                    ),
                                    onSelected: (value) async {
                                      try {
                                        await MembersDb.updateStatus(
                                          doc.id,
                                          value,
                                        );
                                      } on FirebaseException catch (e) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'Failed to update status: ${e.message}',
                                              style: TextStyle(
                                                color: Colors.white,
                                              ),
                                            ),
                                            backgroundColor: Colors.red,
                                          ),
                                        );
                                      }
                                    },
                                    itemBuilder: (context) => [
                                      PopupMenuItem(
                                        value: 'uncalled',
                                        child: Row(
                                          children: [
                                            Icon(
                                              Icons.phone_disabled_rounded,
                                              color: Colors.orange,
                                            ),
                                            SizedBox(width: 10),
                                            Text("Uncalled"),
                                          ],
                                        ),
                                      ),
                                      PopupMenuItem(
                                        value: 'coming',
                                        child: Row(
                                          children: [
                                            Icon(
                                              Icons.thumb_up_off_alt_rounded,
                                              color: Colors.blueAccent,
                                            ),
                                            SizedBox(width: 10),
                                            Text("Coming"),
                                          ],
                                        ),
                                      ),
                                      PopupMenuItem(
                                        value: 'notcoming',
                                        child: Row(
                                          children: [
                                            Icon(
                                              Icons.thumb_down_rounded,
                                              color: Colors.red,
                                            ),
                                            SizedBox(width: 10),
                                            Text("Not Coming"),
                                          ],
                                        ),
                                      ),
                                      PopupMenuItem(
                                        value: 'notreceived',
                                        child: Row(
                                          children: [
                                            Icon(
                                              Icons.not_interested,
                                              color: Colors.red[900],
                                            ),
                                            SizedBox(width: 10),
                                            Text("Not Recieved"),
                                          ],
                                        ),
                                      ),
                                    ],
                                    offset: Offset(0, 50), // ⬅ Adjust if needed
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    tooltip:
                                        'Options', // shown on long press or hover
                                    child: StatusPopupmenuItem(
                                      status: item['status'],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          AnimatedCrossFade(
                            firstChild: SizedBox.shrink(),
                            secondChild: Container(
                              width: double.infinity,
                              color: kSurfaceColor,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16.0,
                                  vertical: 8,
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Tooltip(
                                      message: "Send Message",
                                      waitDuration: Duration(milliseconds: 500),
                                      child: Material(
                                        color: Colors.transparent,
                                        shape: CircleBorder(),
                                        child: InkWell(
                                          onTap: () => openWhatsAppChat(
                                            item['phone_number'],
                                            name: item['name'],
                                            message: _whatsappController.text,
                                          ),
                                          customBorder: CircleBorder(),
                                          child: Container(
                                            width: 45,
                                            height: 45,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: Colors.green,
                                                width: 1,
                                              ),
                                            ),
                                            child: Icon(
                                              FontAwesomeIcons.whatsapp,
                                              size: 22,
                                              color: Colors.green,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),

                                    TextButton.icon(
                                      style: TextButton.styleFrom(
                                        side: BorderSide(
                                          width: 1,
                                          color: kPrimaryColor,
                                        ),
                                      ),
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => MemberDetails(
                                              isEditing: true,
                                              member: item,
                                              id: doc.id,
                                              setCallingState: (id) =>
                                                  setState(() {
                                                    _callingMemberId = id;
                                                  }),
                                            ),
                                          ),
                                        );
                                      },
                                      label: Text("Edit"),
                                      icon: Icon(Icons.edit),
                                    ),
                                    TextButton.icon(
                                      style: TextButton.styleFrom(
                                        side: BorderSide(
                                          width: 1,
                                          color: Colors.red,
                                        ),
                                      ),
                                      onPressed: () async {
                                        bool confirmDelete = await showDialog(
                                          context: context,
                                          builder: (ctx) => AlertDialog(
                                            backgroundColor: kSurfaceColor,
                                            title: Text("Confirm Delete"),
                                            content: Text(
                                              "Are you sure you want to delete this member?",
                                            ),
                                            actions: [
                                              TextButton(
                                                onPressed: () => Navigator.of(
                                                  ctx,
                                                ).pop(false), // Return false
                                                child: Text("Cancel"),
                                              ),
                                              TextButton(
                                                onPressed: () => Navigator.of(
                                                  ctx,
                                                ).pop(true), // Return true
                                                child: Text("Delete"),
                                              ),
                                            ],
                                          ),
                                        );

                                        if (confirmDelete == true) {
                                          try {
                                            if (item["admin"]) {
                                              await AdminsDb.delete(
                                                widget.groupId,
                                                item["phone_number"],
                                              );
                                            }
                                            await MembersDb.deleteMember(
                                              doc.id,
                                            );
                                            await MembersDb.decrementTotalMembersInGroup(
                                              groupId: widget.groupId,
                                            );
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  "Member deleted successfully",
                                                ),
                                                backgroundColor: Colors.green,
                                              ),
                                            );
                                          } on FirebaseException catch (e) {
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  "Error deleting member: $e",
                                                ),
                                                backgroundColor: Colors.red,
                                              ),
                                            );
                                          }
                                        }
                                      },
                                      label: Text(
                                        "Delete",
                                        style: TextStyle(color: Colors.red),
                                      ),
                                      icon: Icon(
                                        Icons.delete,
                                        color: Colors.red,
                                      ),
                                    ),
                                    TextButton.icon(
                                      style: TextButton.styleFrom(
                                        side: BorderSide(
                                          width: 1,
                                          color: Colors.orange,
                                        ),
                                      ),
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => MemberDetails(
                                              id: doc.id,
                                              member: item,
                                              setCallingState: (id) =>
                                                  setState(() {
                                                    _callingMemberId = id;
                                                  }),
                                            ),
                                          ),
                                        );
                                      },
                                      label: Text(
                                        "Info",
                                        style: TextStyle(color: Colors.orange),
                                      ),
                                      icon: Icon(
                                        Icons.info,
                                        color: Colors.orange,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            crossFadeState: isExpanded
                                ? CrossFadeState.showSecond
                                : CrossFadeState.showFirst,
                            duration: Duration(milliseconds: 300),
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
              // Divider(color: Colors.grey[400]),
              SizedBox(height: 60),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AddScreen(groupId: widget.groupId),
            ),
          );
        },
        child: Icon(Icons.add),
        shape: CircleBorder(),
      ),
    );
  }

  @override
  void dispose() {
    _whatsappController.dispose();
    super.dispose();
  }
}
