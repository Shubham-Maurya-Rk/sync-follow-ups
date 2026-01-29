import 'package:flutter/material.dart';
import 'package:functions_management/Db/admins_db.dart';
import 'package:functions_management/Db/groups_db.dart';
import 'package:functions_management/Db/members_db.dart';
import 'package:functions_management/Db/shared_preferences_db.dart';
import 'package:functions_management/utils/theme_colors.dart';

class GroupAction extends StatefulWidget {
  GroupAction({
    this.isEditing = false,
    this.group = const {},
    this.groupId = '',
    super.key,
  });
  final bool isEditing;
  final String groupId;
  Map<String, dynamic> group;

  @override
  State<GroupAction> createState() => _GroupActionState();
}

class _GroupActionState extends State<GroupAction> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    if (widget.isEditing) {
      _nameController.text = widget.group['name'];
      _descriptionController.text = widget.group['description'];
    }
  }

  void _edit() async {
    try {
      setState(() {
        _isSubmitting = true;
      });
      if (!_formKey.currentState!.validate()) return;
      await GroupsDb.update(widget.groupId, {
        'name': _nameController.text.trim(),
        'description': _descriptionController.text.trim(),
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Group updated successfully!',
            style: TextStyle(color: Colors.white),
          ),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Failed to update group: $e',
            style: TextStyle(color: Colors.white),
          ),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
      });
    }
  }

  void _submit() async {
    try {
      setState(() {
        _isSubmitting = true;
      });
      if (!_formKey.currentState!.validate()) return;
      final groupDocRef = await GroupsDb.add(
        _nameController.text.trim(),
        _descriptionController.text.trim(),
      );

      await MembersDb.add(groupId: groupDocRef.id, admin: true);
      await AdminsDb.add(groupDocRef.id);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Group added successfully!',
            style: TextStyle(color: Colors.white),
          ),
          backgroundColor: Colors.green,
        ),
      );
      _nameController.clear();
      _descriptionController.clear();
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Failed to add group: $e',
            style: TextStyle(color: Colors.white),
          ),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    double width = MediaQuery.of(context).size.width;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white, size: 20),
        ),
        centerTitle: true,
        title: Text(
          "${widget.isEditing ? 'EDIT' : 'Add'} GROUP",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Container(
                        height: 50,
                        width: 50,
                        decoration: BoxDecoration(
                          border: Border(
                            left: BorderSide(width: 15, color: kPrimaryColor),
                            bottom: BorderSide(width: 15, color: kPrimaryColor),
                          ),
                          borderRadius: BorderRadius.only(
                            bottomLeft: Radius.circular(100),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Column(
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            "${widget.isEditing ? 'Edit' : 'New'} Group ",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 25,
                              color: kPrimaryColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Icon(Icons.group, color: kPrimaryColor, size: 25),
                        ],
                      ),
                      SizedBox(
                        width: width * 0.85,
                        child: Text(
                          style: TextStyle(
                            height: .9,
                            fontSize: 13,
                            color: Colors.grey,
                          ),
                          textAlign: TextAlign.center,
                          "Hare Krsna Hare Krsna Krsna Krsna Hare Hare\n Hare Ram Hare Ram Ram Ram Ram Hare Hare ✨",
                        ),
                      ),
                      SizedBox(height: 30),
                      Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(left: 20.0),
                              child: Text(
                                "Group name",
                                textAlign: TextAlign.start,
                                style: TextStyle(
                                  color: kPrimaryColor,
                                  fontWeight: FontWeight.bold,
                                  height: .8,
                                ),
                              ),
                            ),
                            Container(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.blue.withOpacity(
                                      0.3,
                                    ), // Blueish shadow
                                    offset: const Offset(
                                      0,
                                      6,
                                    ), // Only at bottom
                                    blurRadius: 12,
                                    spreadRadius: 1,
                                  ),
                                ],
                              ),
                              child: TextFormField(
                                controller: _nameController,
                                decoration: const InputDecoration(
                                  hintText: 'Hare Krsna',
                                  hintStyle: TextStyle(color: Colors.grey),
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 15,
                                    vertical: 10,
                                  ),
                                  border:
                                      InputBorder.none, // No default underline
                                ),
                                validator: (value) {
                                  print("value: $value");
                                  if (value == null || value.trim().isEmpty) {
                                    return 'Please enter group name';
                                  }
                                  return null;
                                },
                              ),
                            ),
                            SizedBox(height: 5),
                            Padding(
                              padding: const EdgeInsets.only(left: 20.0),
                              child: Text(
                                "Group Description",
                                textAlign: TextAlign.start,
                                style: TextStyle(
                                  height: .8,
                                  color: kPrimaryColor,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Container(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.blue.withOpacity(
                                      0.3,
                                    ), // Blueish shadow
                                    offset: const Offset(
                                      0,
                                      6,
                                    ), // Only at bottom
                                    blurRadius: 12,
                                    spreadRadius: 1,
                                  ),
                                ],
                              ),
                              child: TextFormField(
                                controller: _descriptionController,
                                maxLines: null,
                                keyboardType: TextInputType.multiline,
                                decoration: const InputDecoration(
                                  hintStyle: TextStyle(color: Colors.grey),
                                  hintText: 'Type description here',
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 15,
                                    vertical: 10,
                                  ),
                                  border:
                                      InputBorder.none, // No default underline
                                ),
                              ),
                            ),
                            SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 30,
                                      vertical: 15,
                                    ),
                                    shape: const RoundedRectangleBorder(
                                      borderRadius: BorderRadius.only(
                                        topLeft: Radius.circular(10),
                                        bottomLeft: Radius.circular(10),
                                        topRight: Radius.circular(0),
                                        bottomRight: Radius.circular(0),
                                      ),
                                    ),
                                  ),
                                  onPressed: widget.isEditing ? _edit : _submit,
                                  child: Text(
                                    "Done",
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Container(),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Align(
                    alignment: Alignment.bottomLeft,
                    child: Container(
                      height: 80,
                      width: 80,
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(width: 15, color: kPrimaryColor),
                          right: BorderSide(width: 15, color: kPrimaryColor),
                        ),
                        borderRadius: BorderRadius.only(
                          topRight: Radius.circular(100),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
