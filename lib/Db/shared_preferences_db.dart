import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';

class SharedPreferencesDb {
  static SharedPreferences? _prefs;

  static Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  static Future<void> set(String username, String phoneNumber) async {
    await _prefs?.setString('username', username);
    await _prefs?.setString('phone_number', phoneNumber);
  }

  static Future<void> clear() async {
    await _prefs?.clear();
  }

  static String? get username => _prefs?.getString('username');
  static String? get phoneNumber => _prefs?.getString('phone_number');
}
