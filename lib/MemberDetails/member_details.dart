import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:functions_management/Db/admins_db.dart';
import 'package:functions_management/Db/members_db.dart';
import 'package:functions_management/utils/functions.dart';
import 'package:functions_management/utils/theme_colors.dart';
import 'package:intl/intl.dart';

class MemberDetails extends StatefulWidget {
  const MemberDetails({
    this.isEditing = false,
    required this.member,
    required this.id,
    required this.setCallingState,
    super.key,
  });
  final bool isEditing;
  final Map<String, dynamic> member;
  final String id;
  final Function(String) setCallingState;

  @override
  State<MemberDetails> createState() => _MemberDetailsState();
}

class _MemberDetailsState extends State<MemberDetails> {
  final TextEditingController _dobController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneNumberController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  int _interestLevel = 0;
  DateTime? selectedDate;
  bool editing = false;

  @override
  void initState() {
    super.initState();
    _interestLevel = widget.member['interest'];
    if (widget.member['dob'] != null) {
      final dobDay = widget.member['dob']['day'];
      final dobMonth = widget.member['dob']['month'];
      final dobYear = widget.member['dob']['year'];
      selectedDate = DateTime(dobYear!, dobMonth!, dobDay!);
      _dobController.text =
          "${dobDay.toString().padLeft(2, '0')}-${dobMonth.toString().padLeft(2, '0')}-${dobYear.toString()}";
    }
    editing = widget.isEditing;
    _nameController.text = widget.member['name'];
    _phoneNumberController.text = widget.member['phone_number'];
    _descriptionController.text = widget.member['description'];
  }

  Future<void> _pickDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        selectedDate = picked;
        _dobController.text =
            "${picked.day.toString().padLeft(2, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.year}";
      });
    }
  }

  void _save() async {
    String name = _nameController.text;
    String phoneNumber = _phoneNumberController.text;
    String description = _descriptionController.text;
    if (name.isEmpty ||
        phoneNumber.length != 10 ||
        !RegExp(r'^\d{10}$').hasMatch(phoneNumber)) {
      return;
    }
    Map<String, int?>? dob = null;
    if (selectedDate != null) {
      dob = {
        'day': selectedDate?.day,
        'month': selectedDate?.month,
        'year': selectedDate?.year,
      };
    }
    int interest = _interestLevel;
    try {
      if (widget.member['phone_number'] != phoneNumber) {
        bool alreadyExists = await MembersDb.memberExists(
          widget.member['groupId'],
          phoneNumber,
        );
        if (alreadyExists) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Member with this phone number already exists!"),
              backgroundColor: Colors.red,
            ),
          );
          return;
        }
      }
      await MembersDb.updateMember(widget.id, {
        'name': name,
        'phone_number': phoneNumber,
        'description': description,
        'interest': interest,
        'dob': dob,
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Member updated successfully!"),
          backgroundColor: Colors.green,
        ),
      );
      setState(() {
        editing = false;
      });
      Navigator.pop(context);
    } on FirebaseException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message ?? "An error occurred"),
          backgroundColor: Colors.red,
        ),
      );
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    DateTime createdAt = (widget.member['createdAt'] as Timestamp).toDate();
    final formatted = DateFormat('dd MMM yyyy, hh:mm a').format(createdAt);
    final double buttonSize = 80;
    return Scaffold(
      appBar: AppBar(
        title: const Text("Member Details"),
        actions: [
          IconButton(
            disabledColor: Colors.grey[300],
            icon: Icon(Icons.edit),
            onPressed: !editing
                ? () {
                    setState(() {
                      editing = !editing;
                    });
                  }
                : null,
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 110,
                    height: 110,
                    margin: EdgeInsets.only(top: 25),
                    decoration: BoxDecoration(
                      color: kPrimaryColor,
                      borderRadius: BorderRadius.circular(150),
                      // border: Border.all(color: kSurfaceColor, width: .5),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black12,
                          offset: Offset(0, 2),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                    child: Icon(Icons.person, size: 70, color: kSurfaceColor),
                  ),
                  SizedBox(height: 10),
                  Text(
                    widget.member['name'],
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    "+91 ${widget.member['phone_number']}",
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey,
                      height: 0.8,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 20),
            Center(
              child: SizedBox(
                width: MediaQuery.of(context).size.width * .8,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    SizedBox(
                      width: buttonSize,
                      height: buttonSize,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kSurfaceColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(color: Colors.blue),
                          ),
                          padding: EdgeInsets.zero,
                        ),
                        onPressed: () {
                          // Call action
                          makeDirectCall(
                            context,
                            widget.id,
                            widget.member['phone_number'],
                            widget.setCallingState,
                          );
                        },
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.call, color: Colors.blue, size: 25),
                            SizedBox(height: 4),
                            Text(
                              "Call",
                              style: TextStyle(
                                color: Colors.blue,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(
                      width: buttonSize,
                      height: buttonSize,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kSurfaceColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(color: Colors.green),
                          ),
                          padding: EdgeInsets.zero,
                        ),
                        onPressed: () {
                          // WhatsApp action
                          openWhatsAppChat(
                            widget.member['phone_number'],
                            name: widget.member['name'],
                          );
                        },
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              FontAwesomeIcons.whatsapp,
                              color: Colors.green,
                              size: 25,
                            ),
                            SizedBox(height: 4),
                            Text(
                              "Message",
                              style: TextStyle(
                                color: Colors.green,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(
                      width: buttonSize,
                      height: buttonSize,
                      child: Tooltip(
                        message: widget.member['admin']
                            ? "Remove Admin"
                            : "Make Admin",
                        waitDuration: Duration(milliseconds: 300),
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: kSurfaceColor,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(
                                color: widget.member['admin']
                                    ? Colors.redAccent
                                    : Colors.amber,
                              ),
                            ),
                            padding: EdgeInsets.zero,
                          ),
                          onPressed: () async {
                            try {
                              bool? confirmed = await showDialog<bool>(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  backgroundColor: kSurfaceColor,
                                  title: Text(
                                    widget.member['admin']
                                        ? 'Remove Admin'
                                        : 'Make Admin',
                                  ),
                                  content: Text(
                                    widget.member['admin']
                                        ? 'Are you sure you want to remove admin privileges from this user?'
                                        : 'Are you sure you want to make this user an admin?',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(ctx, false),
                                      child: Text('Cancel'),
                                    ),
                                    TextButton(
                                      onPressed: () => Navigator.pop(ctx, true),
                                      child: Text('Confirm'),
                                    ),
                                  ],
                                ),
                              );
                              if (confirmed != true) return;
                              if (widget.member['admin']) {
                                await MembersDb.removeAdmin(widget.id);
                                await AdminsDb.delete(
                                  widget.member['groupId'],
                                  widget.member['phone_number'],
                                );
                              } else {
                                await MembersDb.makeAdmin(widget.id);
                                await AdminsDb.add(
                                  widget.member['groupId'],
                                  phone_number: widget.member['phone_number'],
                                );
                              }
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    widget.member['admin']
                                        ? "Removed admin"
                                        : "Made admin",
                                  ),
                                  backgroundColor: Colors.green,
                                ),
                              );
                              Navigator.pop(context);
                            } on FirebaseException catch (e) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    e.message ?? "An error occurred",
                                  ),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          },
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                widget.member['admin']
                                    ? Icons.person_off
                                    : FontAwesomeIcons.userShield,
                                color: widget.member['admin']
                                    ? Colors.redAccent
                                    : Colors.amber,
                                size: 25,
                              ),
                              SizedBox(height: 4),
                              Text(
                                widget.member['admin']
                                    ? "Rm Admin"
                                    : "Mk Admin",
                                style: TextStyle(
                                  fontSize: 12,
                                  color: widget.member['admin']
                                      ? Colors.redAccent
                                      : Colors.amber,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.only(left: 20.0),
              child: Text(
                "Name",
                textAlign: TextAlign.start,
                style: TextStyle(
                  color: kPrimaryColor,
                  fontWeight: FontWeight.bold,
                  height: .8,
                ),
              ),
            ),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: Colors.blue.withOpacity(0.3), // Blueish shadow
                    offset: const Offset(0, 6), // Only at bottom
                    blurRadius: 12,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: TextFormField(
                enabled: editing,
                controller: _nameController,
                style: TextStyle(color: Colors.black),
                decoration: const InputDecoration(
                  hintText: 'Hare Krsna',
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 10,
                  ),
                  border: InputBorder.none, // No default underline
                ),
              ),
            ),
            SizedBox(height: 5),
            Padding(
              padding: const EdgeInsets.only(left: 20.0),
              child: Text(
                "Phone number",
                textAlign: TextAlign.start,
                style: TextStyle(
                  color: kPrimaryColor,
                  fontWeight: FontWeight.bold,
                  height: .8,
                ),
              ),
            ),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: Colors.blue.withOpacity(0.3), // Blueish shadow
                    offset: const Offset(0, 6), // Only at bottom
                    blurRadius: 12,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: TextFormField(
                enabled: editing,
                style: TextStyle(color: Colors.black),
                maxLength: 10,
                keyboardType: TextInputType.phone,
                controller: _phoneNumberController,
                decoration: const InputDecoration(
                  hintText: '98xxx xxxxxx',
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 10,
                  ),
                  border: InputBorder.none, // No default underline
                ),
              ),
            ),
            SizedBox(height: 5),
            Padding(
              padding: const EdgeInsets.only(left: 20.0),
              child: Text(
                "Description",
                textAlign: TextAlign.start,
                style: TextStyle(
                  color: kPrimaryColor,
                  fontWeight: FontWeight.bold,
                  height: .8,
                ),
              ),
            ),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: Colors.blue.withOpacity(0.3), // Blueish shadow
                    offset: const Offset(0, 6), // Only at bottom
                    blurRadius: 12,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: TextFormField(
                controller: _descriptionController,
                enabled: editing,
                style: TextStyle(color: Colors.black),
                decoration: const InputDecoration(
                  hintText: 'Add Description',
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 10,
                  ),
                  border: InputBorder.none, // No default underline
                ),
              ),
            ),
            SizedBox(height: 5),
            Padding(
              padding: const EdgeInsets.only(left: 20.0),
              child: Text(
                "DOB",
                textAlign: TextAlign.start,
                style: TextStyle(
                  color: kPrimaryColor,
                  fontWeight: FontWeight.bold,
                  height: .8,
                ),
              ),
            ),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: Colors.blue.withOpacity(0.3), // Blueish shadow
                    offset: const Offset(0, 6), // Only at bottom
                    blurRadius: 12,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: TextFormField(
                controller: _dobController,
                style: TextStyle(color: Colors.black),
                readOnly: true,
                enabled: editing,
                onTap: editing ? () => _pickDate(context) : null,
                decoration: const InputDecoration(
                  hintText: 'Select DOB',
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 10,
                  ),
                  border: InputBorder.none,
                ),
              ),
            ),
            SizedBox(height: 5),
            Padding(
              padding: const EdgeInsets.only(left: 20.0),
              child: Text(
                "Interest",
                textAlign: TextAlign.start,
                style: TextStyle(
                  color: kPrimaryColor,
                  fontWeight: FontWeight.bold,
                  height: .8,
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 20.0),
                  child: Wrap(
                    children: [
                      Icon(
                        _interestLevel >= 1 ? Icons.star : Icons.star_border,
                        color: Colors.orange,
                      ),
                      Icon(
                        _interestLevel >= 2 ? Icons.star : Icons.star_border,
                        color: Colors.orange,
                      ),
                      Icon(
                        _interestLevel >= 3 ? Icons.star : Icons.star_border,
                        color: Colors.orange,
                      ),
                    ],
                  ),
                ),
                if (editing)
                  Padding(
                    padding: const EdgeInsets.only(left: 20.0),
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.remove_circle_outline,
                            size: 40,
                            color: kPrimaryColor,
                          ),
                          onPressed: () {
                            setState(() {
                              if (_interestLevel > 0) _interestLevel--;
                            });
                          },
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8.0),
                          child: Text(
                            _interestLevel.toString(),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.add_circle_outline,
                            size: 40,
                            color: kPrimaryColor,
                          ),
                          onPressed: () {
                            setState(() {
                              if (_interestLevel < 3) _interestLevel++;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.only(left: 20.0),
              child: Text(
                "Registered by",
                textAlign: TextAlign.start,
                style: TextStyle(
                  color: kPrimaryColor,
                  fontWeight: FontWeight.bold,
                  height: .8,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 20.0),
              child: Text(
                widget.member['createdBy']['name'],
                style: TextStyle(fontSize: 18),
              ),
            ),
            SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.only(left: 20.0),
              child: Text(
                "Registered on",
                textAlign: TextAlign.start,
                style: TextStyle(
                  color: kPrimaryColor,
                  fontWeight: FontWeight.bold,
                  height: .8,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 20.0),
              child: Text(formatted, style: const TextStyle(fontSize: 18)),
            ),
            SizedBox(height: 20),
            if (editing)
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: () {
                      setState(() {
                        editing = false;
                        _interestLevel = widget.member['interest'];
                      });
                      _nameController.text = widget.member['name'];
                      _phoneNumberController.text =
                          widget.member['phone_number'];
                      _descriptionController.text =
                          widget.member['description'];
                      if (widget.member['dob'] != null) {
                        final dobDay = widget.member['dob']['day'];
                        final dobMonth = widget.member['dob']['month'];
                        final dobYear = widget.member['dob']['year'];
                        selectedDate = DateTime(dobYear!, dobMonth!, dobDay!);
                        _dobController.text =
                            "${dobDay.toString().padLeft(2, '0')}-${dobMonth.toString().padLeft(2, '0')}-${dobYear.toString()}";
                      } else {
                        _dobController.text = '';
                      }
                    },
                    child: Text("Cancel"),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: kPrimaryColor),
                    ),
                  ),
                  SizedBox(width: 10),
                  ElevatedButton(onPressed: _save, child: Text("  Save  ")),
                  SizedBox(width: 15),
                ],
              ),
            SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _dobController.dispose();
    _nameController.dispose();
    _phoneNumberController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }
}
