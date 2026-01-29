import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:functions_management/GroupAction/group_action.dart';
import 'package:functions_management/Db/groups_db.dart';
import 'package:functions_management/Db/shared_preferences_db.dart';
import 'package:functions_management/main.dart';
import 'package:functions_management/utils/body.dart';
import 'package:functions_management/utils/theme_colors.dart';
import 'package:functions_management/MembersList/members_list.dart';

class Home extends StatefulWidget {
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  StreamSubscription? _groupSubscription;
  String _filterType = "all";
  bool _showSearch = false, _isLoading = true;
  List<Map<String, dynamic>> _allGroups = [], _filteredGroups = [];
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Future.microtask(() async {
    //   await testNotificationNow();
    //   await initNotifications();
    //   _fetchGroups();
    // });
    _fetchGroups();
  }

  void _toggleSearch() {
    setState(() {
      _showSearch = !_showSearch;
    });
  }

  Future<void> _refreshGroups() async {
    await _groupSubscription?.cancel();
    _fetchGroups();
  }

  void _fetchGroups() async {
    _groupSubscription = GroupsDb.getAllSnapshot().listen(
      (data) {
        setState(() {
          _allGroups = data;
          _filteredGroups = data;
          _isLoading = false;
        });
      },
      onError: (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error fetching groups: $e',
              style: TextStyle(color: Colors.white),
            ),
            backgroundColor: Colors.red,
          ),
        );
        setState(() {
          _isLoading = false;
        });
      },
    );
  }

  @override
  void _applyFilters() {
    List<Map<String, dynamic>> result = _allGroups;

    // Apply search filter
    String _searchQuery = _searchController.text.toLowerCase();
    if (_searchQuery.isNotEmpty) {
      result = result
          .where(
            (group) =>
                group['name'].toLowerCase().contains(_searchQuery) ||
                group['description'].toLowerCase().contains(_searchQuery),
          )
          .toList();
    }
    // Apply stared/unstared filter
    if (_filterType == 'stared') {
      result = result.where((group) => group['favourite'] == true).toList();
    } else if (_filterType == 'unstared') {
      result = result.where((group) => group['favourite'] != true).toList();
    }

    setState(() {
      _filteredGroups = result;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _showSearch
            ? AnimatedContainer(
                duration: Duration(milliseconds: 300),
                width: 250,
                child: TextField(
                  controller: _searchController,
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
                    _applyFilters();
                  },
                ),
              )
            : Text("Home"),
        actions: [
          IconButton(
            icon: Icon(_showSearch ? Icons.close : Icons.search),
            onPressed: () {
              _toggleSearch();
              _searchController.clear();
              _applyFilters();
            },
          ),
          PopupMenuButton<String>(
            color: kSurfaceColor,
            onSelected: (value) {
              setState(() {
                _filterType = value;
              });
              _applyFilters();
            },
            itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
              PopupMenuItem<String>(
                value: 'all',
                child: Wrap(
                  children: [
                    Icon(Icons.group, color: kPrimaryColor, size: 20),
                    Text(' All Groups'),
                  ],
                ),
              ),
              PopupMenuItem<String>(
                value: 'stared',
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Icon(Icons.star, color: Colors.orange, size: 20),
                    Text(' Stared'),
                  ],
                ),
              ),
              PopupMenuItem<String>(
                value: 'unstared',
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Icon(Icons.star_border, color: Colors.orange, size: 20),
                    Text(' Unstared'),
                  ],
                ),
              ),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12.0),
              child: Icon(Icons.filter_alt_sharp),
            ),
          ),
          PopupMenuButton<String>(
            color: kSurfaceColor,
            onSelected: (value) async {
              if (value == 'logout') {
                await FirebaseAuth.instance.signOut();
                await SharedPreferencesDb.clear();
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => MyHomePage()),
                  (route) => false,
                );
              }
            },
            itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
              PopupMenuItem<String>(
                textStyle: TextStyle(color: Colors.black),
                enabled: false, // makes it non-clickable
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      SharedPreferencesDb.username ?? 'Your name',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                      // overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      FirebaseAuth.instance.currentUser?.email ?? '',
                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              PopupMenuItem<String>(
                value: 'logout',
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Icon(Icons.logout, color: Colors.red, size: 20),
                    Text(' Logout', style: TextStyle(color: Colors.red)),
                  ],
                ),
              ),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12.0),
              child: CircleAvatar(
                radius: 14,
                backgroundImage: AssetImage(
                  'assets/images/profile.jpg',
                ), // or NetworkImage
              ),
            ),
          ),
        ],
      ),
      body: Body(
        child: RefreshIndicator(
          onRefresh: _refreshGroups,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: MediaQuery.of(context).size.height,
              ),
              child: Column(
                children: [
                  _isLoading
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 100.0),
                            child: CircularProgressIndicator(),
                          ),
                        )
                      : _filteredGroups.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.only(top: 100.0),
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.search_off,
                                  size: 60,
                                  color: Colors.grey,
                                ),
                                SizedBox(height: 12),
                                Text(
                                  "No groups found",
                                  style: TextStyle(
                                    fontSize: 18,
                                    color: Colors.grey[700],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView.builder(
                          shrinkWrap: true,
                          physics: NeverScrollableScrollPhysics(),
                          itemCount: _filteredGroups.length,
                          itemBuilder: (context, index) {
                            final group = _filteredGroups[index];
                            return ListTile(
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => MembersList(
                                    groupId: group['groupId'],
                                    adminDocId: group['adminDocId'],
                                  ),
                                ),
                              ),
                              leading: CircleAvatar(
                                backgroundColor: getRandomColor(
                                  group['groupId'],
                                ),
                                child: Icon(Icons.group),
                              ),
                              title: Text(
                                group['name'],
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              subtitle: Tooltip(
                                message: group['description'],
                                child: Text(
                                  group['description'].length > 25
                                      ? group['description'].substring(0, 25) +
                                            '...'
                                      : group['description'],
                                ),
                              ),
                              trailing: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Wrap(
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Text(group['total_members'].toString()),
                                      Icon(Icons.person, size: 10),
                                    ],
                                  ),
                                  if (group['favourite'] == true)
                                    Icon(
                                      Icons.star,
                                      size: 20,
                                      color: Colors.orange,
                                    ),
                                ],
                              ),
                            );
                          },
                        ),

                  SizedBox(height: 60),
                ],
              ),
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        shape: CircleBorder(),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => GroupAction()),
          );
        },
        child: Icon(Icons.group_add_outlined),
      ),
    );
  }

  @override
  void dispose() {
    _groupSubscription?.cancel();
    _searchController.dispose();
    super.dispose();
  }
}
