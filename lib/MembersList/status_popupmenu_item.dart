import 'package:flutter/material.dart';

class StatusPopupmenuItem extends StatelessWidget {
  StatusPopupmenuItem({required this.status, super.key});
  String status;

  @override
  Widget build(BuildContext context) {
    Color color = Colors.amber;
    IconData icon = Icons.phone_disabled_rounded;
    switch (status) {
      case "uncalled":
        color = Colors.orange;
        icon = Icons.phone_disabled_rounded;
        break;
      case "coming":
        color = Colors.blueAccent;
        icon = Icons.thumb_up_off_alt_rounded;
        break;
      case "notcoming":
        color = Colors.red;
        icon = Icons.thumb_down_rounded;
        break;
      case "notreceived":
        color = Colors.red[900]!;
        icon = Icons.not_interested;
        break;
      default:
        color = Colors.orange;
        icon = Icons.phone_disabled_rounded;
    }
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        border: Border.all(width: 1, color: color),
      ),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Icon(icon, size: 20, color: color),
          Icon(Icons.arrow_drop_down_rounded, color: color),
        ],
      ),
    );
  }
}
