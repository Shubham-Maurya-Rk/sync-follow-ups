import 'package:flutter/material.dart';
import 'package:functions_management/Auth/auth.dart';
import 'package:functions_management/Db/shared_preferences_db.dart';
import 'package:functions_management/Home/home.dart';
import 'utils/theme_colors.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

// https://dribbble.com/shots/25448964-Smart-Call-App
// https://dribbble.com/shots/15708978-Contact-App
/// The main entry point of the application.
///
/// The function first initializes the Flutter engine, then the Firebase
/// services, and finally runs the application.
///
/// The [Firebase.initializeApp] call is needed to initialize the Firebase
/// services for the app.
// final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
//     FlutterLocalNotificationsPlugin();

void main() async {
  // tz.initializeTimeZones();
  // Ensure that the Flutter engine is initialized.
  WidgetsFlutterBinding.ensureInitialized();
  // const AndroidInitializationSettings initializationSettingsAndroid =
  //     AndroidInitializationSettings('@mipmap/ic_launcher');
  // const InitializationSettings initializationSettings = InitializationSettings(
  //   android: initializationSettingsAndroid,
  // );
  // await flutterLocalNotificationsPlugin.initialize(initializationSettings);

  // Initialize the Firebase services for the app.
  // This call is required to use Firebase services in the app.
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await SharedPreferencesDb.init();
  // Run the application.
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SyncFollowUps',
      theme: customTheme,
      home: MyHomePage(),
    );
  }
}

class MyHomePage extends StatelessWidget {
  const MyHomePage({super.key});
  Future<bool> isLoggedIn() async {
    return SharedPreferencesDb.phoneNumber != null;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: isLoggedIn(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Center(child: CircularProgressIndicator());
        }
        if (snapshot.data == true) {
          return Home(); // show main app
        } else {
          return AuthScreen(); // show auth screen
        }
      },
    );
  }
}
