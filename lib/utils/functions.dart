import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_phone_direct_caller/flutter_phone_direct_caller.dart';
import 'package:functions_management/Db/members_db.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:phone_state/phone_state.dart';

Future<void> makeDirectCall(
  BuildContext context,
  String docId,
  String number,
  Function(String) setCallingState,
) async {
  // 1. Check and request phone permission
  PermissionStatus status = await Permission.phone.status;

  if (status.isGranted || await Permission.phone.request().isGranted) {
    // 2. Listen to call state
    StreamSubscription<PhoneState>? subscription;

    subscription = PhoneState.stream.listen((PhoneState event) async {
      // print('📞 Phone state: ${event.status}');
      if (event.status == PhoneStateStatus.CALL_STARTED) {
        // print('⏰ Call started!');
        await MembersDb.markCallingTrue(docId);
        setCallingState(docId);
      } else if (event.status == PhoneStateStatus.CALL_ENDED) {
        // print('✅ Call ended!');
        await MembersDb.markCallingFalse(docId);
        setCallingState("");
        subscription?.cancel();
      }
    });

    // 3. Trigger the call
    bool? success = await FlutterPhoneDirectCaller.callNumber(number);

    if (success != true) {
      print('⚠️ Failed to initiate call');
      subscription.cancel(); // cancel listener if call failed
    }
  } else if (status.isPermanentlyDenied) {
    _showPermissionDialog(context, openSettings: true);
  } else {
    _showPermissionDialog(context);
  }
}

void _showPermissionDialog(BuildContext context, {bool openSettings = false}) {
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: Colors.white,
      title: Text("Permission Required"),
      content: Text(
        openSettings
            ? "Phone call permission is permanently denied. Please enable it from app settings."
            : "This app needs call permission to make direct calls.",
      ),
      actions: [
        if (openSettings)
          TextButton(
            onPressed: () {
              openAppSettings();
              Navigator.pop(ctx);
            },
            child: Text("Open Settings"),
          ),
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text("Cancel")),
      ],
    ),
  );
}

Future<void> openWhatsAppChat(
  String phoneNumber, {
  String message = "",
  String name = "",
}) async {
  message = message.replaceFirst("{name}", name);
  final encoded = Uri.encodeComponent(message);
  final nativeUri = Uri.parse(
    "whatsapp://send?phone=91$phoneNumber&text=$encoded",
  );
  final webUri = Uri.parse(
    "https://api.whatsapp.com/send?phone=91$phoneNumber&text=$encoded",
  );

  try {
    await launchUrl(nativeUri, mode: LaunchMode.externalApplication);
  } catch (e) {
    print("Fallback to web: $e");
    await launchUrl(webUri, mode: LaunchMode.externalApplication);
  }
}
