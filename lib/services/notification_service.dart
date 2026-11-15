import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

// Top-level background handler untuk FCM
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Background FCM notification handling
}

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  bool _initialized = false;

  /// Inisialisasi service (Panggil di main.dart)
  Future<void> initialize() async {
    if (_initialized) return;

    // 1. Inisialisasi Timezone
    tz.initializeTimeZones();

    // 2. Setup Local Notifications
    const AndroidInitializationSettings androidSettings = AndroidInitializationSettings('@mipmap/launcher_icon');
    const DarwinInitializationSettings iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (response) {
        // Handle saat notifikasi diklik
      },
    );

    // 3. Setup FCM & Background Handler
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // 4. Listener saat app aktif di foreground
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      final notification = message.notification;
      final title = notification?.title ?? message.data['title'] ?? 'Kalorin';
      final body = notification?.body ?? message.data['body'] ?? 'Ada pembaruan nutrisi untuk Anda.';

      showInstantNotification(
        title: title,
        body: body,
      );
    });

    // 5. Listener saat notifikasi diketuk dari background
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      debugPrint('Notifikasi FCM diketuk oleh pengguna: ${message.messageId}');
    });

    _initialized = true;
  }

  /// Request permission dan simpan FCM token ke profil user di Firestore
  Future<void> setupUserNotifications(String uid) async {
    try {
      // Minta izin ke OS (Android 13+ / iOS)
      final settings = await _fcm.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if (settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional) {
        // Ambil FCM Token
        final token = await _fcm.getToken();
        if (token != null) {
          await _db.collection('users').doc(uid).set({
            'fcmToken': token,
            'fcmTokenUpdatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
        }

        // Token refresh listener
        _fcm.onTokenRefresh.listen((newToken) {
          _db.collection('users').doc(uid).update({
            'fcmToken': newToken,
            'fcmTokenUpdatedAt': FieldValue.serverTimestamp(),
          });
        });
      }
    } catch (e) {
      debugPrint('Error setupUserNotifications: $e');
    }
  }

  /// Tampilkan notifikasi instan
  Future<void> showInstantNotification({
    required String title,
    required String body,
  }) async {
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'kalorin_general_channel',
      'Informasi & Rekomendasi Kalorin',
      importance: Importance.max,
      priority: Priority.high,
      showWhen: true,
    );

    const NotificationDetails details = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(),
    );

    await _localNotifications.show(
      id: DateTime.now().millisecond,
      title: title,
      body: body,
      notificationDetails: details,
    );
  }

  /// Batalkan semua jadwal notifikasi lokal
  Future<void> cancelAllReminders() async {
    await _localNotifications.cancelAll();
  }

  /// Jadwalkan pengingat makan adaptif harian berdasarkan `mealsPerDay` (2x, 3x, 4x)
  Future<void> scheduleAdaptiveMealReminders({
    required int mealsPerDay,
    required bool isEnabled,
  }) async {
    // Selalu bersihkan alarm sebelumnya sebelum menjadwalkan yang baru
    await cancelAllReminders();

    if (!isEnabled) return;

    if (mealsPerDay == 2) {
      // 2x Makan (Intermittent Fasting)
      await _scheduleDailyNotification(
        id: 101,
        hour: 12,
        minute: 0,
        title: '☀️ Waktunya Makan Pertama!',
        body: 'Buka jendela makan Anda dengan nutrisi seimbang. Jangan lupa catat di Kalorin ya!',
      );
      await _scheduleDailyNotification(
        id: 102,
        hour: 18,
        minute: 30,
        title: '🌙 Sesi Makan Terakhir Hari Ini',
        body: 'Santap makan malam sebelum jendela puasa (fasting) dimulai. Cek menu malammu!',
      );
    } else if (mealsPerDay == 4) {
      // 4x Makan (+ Camilan Sore)
      await _scheduleDailyNotification(
        id: 201,
        hour: 7,
        minute: 30,
        title: '🌅 Waktunya Sarapan Sehat',
        body: 'Isi energimu pagi ini! Foto piringmu atau catat cepat di Kalorin.',
      );
      await _scheduleDailyNotification(
        id: 202,
        hour: 12,
        minute: 30,
        title: '☀️ Jam Istirahat & Makan Siang',
        body: 'Waktunya makan siang! Cek sisa kuota kalori harianmu.',
      );
      await _scheduleDailyNotification(
        id: 203,
        hour: 16,
        minute: 0,
        title: '🍎 Waktu Camilan Sehat',
        body: 'Pilih camilan buah atau kacang kaya serat untuk penahan lapar sore ini.',
      );
      await _scheduleDailyNotification(
        id: 204,
        hour: 19,
        minute: 30,
        title: '🌙 Pengingat Makan Malam',
        body: 'Makan malam porsi pas sebelum beristirahat. Jaga konsistensi target kalorimu!',
      );
    } else {
      // 3x Makan Standar
      await _scheduleDailyNotification(
        id: 301,
        hour: 7,
        minute: 30,
        title: '🌅 Waktunya Sarapan Sehat',
        body: 'Awali pagi dengan nutrisi terbaik! Jangan lupa log sarapanmu di Kalorin.',
      );
      await _scheduleDailyNotification(
        id: 302,
        hour: 12,
        minute: 30,
        title: '☀️ Sudah Makan Siang?',
        body: 'Foto piring makan siangmu dan cek persentase kalori yang sudah terpenuhi.',
      );
      await _scheduleDailyNotification(
        id: 303,
        hour: 19,
        minute: 0,
        title: '🌙 Pengingat Makan Malam',
        body: 'Makan malam bergizi sebelum beristirahat. Cek jadwal menu hari ini di Meal Plan!',
      );
    }
  }

  /// Helper untuk mendaftarkan jadwal harian
  Future<void> _scheduleDailyNotification({
    required int id,
    required int hour,
    required int minute,
    required String title,
    required String body,
  }) async {
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'kalorin_reminders_channel',
      'Pengingat Jam Makan',
      channelDescription: 'Notifikasi otomatis pengingat jam makan harian sesuai jadwal Anda',
      importance: Importance.high,
      priority: Priority.high,
    );

    const NotificationDetails details = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(),
    );

    final now = tz.TZDateTime.now(tz.local);
    var scheduledDate = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);

    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    await _localNotifications.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: scheduledDate,
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }
}

