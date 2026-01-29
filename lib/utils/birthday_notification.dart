import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:functions_management/Db/shared_preferences_db.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;

final flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
Future<void> initNotifications() async {
  tz.initializeTimeZones();
  await requestPermissions();
  await createNotificationChannel();
  await testNotificationNow();
  await scheduleBirthdayNotificationsFromFirestore();
}

Future<void> scheduleBirthdayNotificationsFromFirestore() async {
  tz.initializeTimeZones();
  final myPhone = SharedPreferencesDb.phoneNumber;
  if (myPhone == null || myPhone.isEmpty) return;

  // Step 1: Setup Android channel
  const AndroidNotificationChannel channel = AndroidNotificationChannel(
    'birthday_channel',
    'Birthday Reminders',
    description: 'Channel for birthday notifications',
    importance: Importance.max,
  );

  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >()
      ?.createNotificationChannel(channel);

  final firestore = FirebaseFirestore.instance;

  // Step 2: Get group IDs where current user is admin
  final adminSnapshot = await firestore
      .collection('admins')
      .where('phone_number', isEqualTo: myPhone)
      .get();

  final groupIds = adminSnapshot.docs.map((doc) => doc['groupId']).toList();
  if (groupIds.isEmpty) return;

  // Step 3: Get all members from these groups
  final memberSnapshot = await firestore
      .collection('members')
      .where('groupId', whereIn: groupIds)
      .get();

  final now = DateTime.now();

  for (var doc in memberSnapshot.docs) {
    final data = doc.data();
    final name = data['name'] ?? 'Member';
    final dob = data['dob']; // Expected: {day: int, month: int, year: int}

    if (dob != null && dob['day'] is int && dob['month'] is int) {
      final int day = dob['day'];
      final int month = dob['month'];

      // Validate date
      if (day < 1 || day > 31 || month < 1 || month > 12) continue;

      DateTime nextBirthday = DateTime(now.year, month, day);
      if (nextBirthday.isBefore(now)) {
        nextBirthday = DateTime(now.year + 1, month, day);
      }

      // Schedule at 9:00 AM local time
      final tz.TZDateTime scheduledDate = tz.TZDateTime(
        tz.local,
        nextBirthday.year,
        month,
        day,
        0,
        0,
      );

      await flutterLocalNotificationsPlugin.zonedSchedule(
        doc.id.hashCode,
        "🎂 ${name}'s Birthday Today!",
        "Wish ${name} a happy birthday 🎉",
        scheduledDate,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'birthday_channel',
            'Birthday Reminders',
            channelDescription: 'Reminds you about member birthdays',
            importance: Importance.max,
            priority: Priority.high,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.dayOfMonthAndTime,
      );

      print("✅ Scheduled birthday for $name on $scheduledDate");
    }
  }
}

Future<void> requestPermissions() async {
  final androidPlugin = flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  if (androidPlugin != null) {
    final granted = await androidPlugin.requestNotificationsPermission();
    print("Notification permission granted: $granted");
  } else {
    print("Android plugin not available");
  }
}

Future<void> testNotificationNow() async {
  final scheduledTime = tz.TZDateTime.now(tz.local).add(Duration(seconds: 30));
  print("🔔 Scheduling short delay for: $scheduledTime");

  await flutterLocalNotificationsPlugin.zonedSchedule(
    88888,
    "⏳ Short Delay Test",
    "Should fire in 30 seconds",
    scheduledTime,
    const NotificationDetails(
      android: AndroidNotificationDetails(
        'test_channel',
        'Test Channel',
        channelDescription: '30-second test',
        importance: Importance.max,
        priority: Priority.high,
      ),
    ),
    androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    matchDateTimeComponents: null,
  );
}

Future<void> createNotificationChannel() async {
  const AndroidNotificationChannel channel = AndroidNotificationChannel(
    'birthday_channel', // Must match channel ID in notifications
    'Birthday Reminders',
    description: 'Channel for birthday notifications',
    importance: Importance.max,
  );

  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >()
      ?.createNotificationChannel(channel);
}
