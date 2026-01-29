import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:functions_management/utils/theme_colors.dart';

class WhatsAppStyleTextField extends StatefulWidget {
  const WhatsAppStyleTextField({Key? key, required this.controller})
    : super(key: key);
  final TextEditingController controller;

  @override
  _WhatsAppStyleTextFieldState createState() => _WhatsAppStyleTextFieldState();
}

class _WhatsAppStyleTextFieldState extends State<WhatsAppStyleTextField> {
  final FocusNode _focusNode = FocusNode();

  bool _isShrunk = true;
  bool _isFocused = false;

  void _shrinkTextField() {
    setState(() {
      _isShrunk = true;
      _focusNode.unfocus();
    });
  }

  void _handleFocusChange() {
    setState(() {
      _isFocused = _focusNode.hasFocus;
      if (_isFocused && _isShrunk) {
        _isShrunk = false;
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_handleFocusChange);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: Duration(milliseconds: 300),
      margin: EdgeInsets.fromLTRB(5, 5, 5, 0),
      decoration: BoxDecoration(
        color: kSurfaceColor,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 3)),
        ],
      ),
      child: TextField(
        controller: widget.controller,
        focusNode: _focusNode,
        keyboardType: TextInputType.multiline,
        minLines: 1,
        maxLines: _isShrunk ? 1 : null, // null = auto-expand as user types
        decoration: InputDecoration(
          prefixIcon: Icon(FontAwesomeIcons.whatsapp, color: Colors.green),
          hintText: "Type your message...",
          hintStyle: TextStyle(color: Colors.grey[600]),
          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          border: InputBorder.none,
          suffixIcon: _isFocused
              ? IconButton(
                  icon: Icon(Icons.check, color: Colors.teal),
                  onPressed: _shrinkTextField,
                )
              : null,
        ),
        style: TextStyle(fontSize: 15),
      ),
    );
  }
}
