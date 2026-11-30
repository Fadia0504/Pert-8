import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'package:latihan_week8/firebase_options.dart';
import 'package:latihan_week8/notification_detail_screen.dart';

/// Navigator global agar halaman detail notifikasi
/// dapat dibuka dari NotificationService.
final GlobalKey<NavigatorState> navigatorKey =
    GlobalKey<NavigatorState>();

/// Handler pesan saat aplikasi berada di background.
/// Fungsi wajib top-level dan menggunakan pragma.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(
    RemoteMessage message) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  debugPrint('[FCM] Background message: ${message.messageId}');
  debugPrint('[FCM] Data: ${message.data}');
}

/// Service Firebase Cloud Messaging.
class NotificationService {
  NotificationService._();

  static final FirebaseMessaging _messaging =
      FirebaseMessaging.instance;

  static final FlutterLocalNotificationsPlugin _localNotif =
      FlutterLocalNotificationsPlugin();

  static const AndroidNotificationChannel _channel =
      AndroidNotificationChannel(
    'high_importance_channel',
    'Notifikasi Penting',
    description: 'Channel notifikasi Firebase',
    importance: Importance.max,
  );

  static Future<void> init() async {
    // Minta izin notifikasi.
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    debugPrint(
      '[FCM] Permission: ${settings.authorizationStatus}',
    );

    // Inisialisasi local notification.
    const androidInit =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    await _localNotif.initialize(
      settings: const InitializationSettings(
        android: androidInit,
      ),
      onDidReceiveNotificationResponse:
          (NotificationResponse response) {
        if (response.payload != null) {
          _openDetail(
            jsonDecode(response.payload!)
                as Map<String, dynamic>,
          );
        }
      },
    );

    // Buat notification channel Android.
    await _localNotif
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_channel);

    // Ambil FCM token.
    try {
      final token = await _messaging.getToken();

      debugPrint('[FCM] TOKEN: $token');
    } catch (e) {
      debugPrint('[FCM] Gagal mengambil token: $e');
    }

    _messaging.onTokenRefresh.listen((newToken) async {
      debugPrint('[FCM] Token diperbarui');

      await saveTokenToFirestore(token: newToken);
    });

    FirebaseMessaging.onMessage.listen(
      _showForegroundNotification,
    );

    // Aplikasi dibuka dari notifikasi saat background.
    FirebaseMessaging.onMessageOpenedApp.listen(
      (RemoteMessage message) {
        debugPrint('[FCM] Dibuka dari background');

        _openDetail(_messageToMap(message));
      },
    );

    // Aplikasi dibuka melalui notifikasi saat terminated.
    final initialMessage =
        await _messaging.getInitialMessage();

    if (initialMessage != null) {
      debugPrint('[FCM] Dibuka dari terminated');

      _openDetail(_messageToMap(initialMessage));
    }

    // Handle local notification yang membuka aplikasi.
    final launchDetails =
        await _localNotif.getNotificationAppLaunchDetails();

    final payload =
        launchDetails?.notificationResponse?.payload;

    if ((launchDetails?.didNotificationLaunchApp ?? false) &&
        payload != null) {
      _openDetail(
        jsonDecode(payload) as Map<String, dynamic>,
      );
    }
  }

  /// Subscribe perangkat ke topic kelas.
  static Future<void> subscribeToTopic() async {
    await _messaging.subscribeToTopic('kelas');

    debugPrint('[FCM] Berhasil subscribe ke topic kelas');
  }

  /// Unsubscribe perangkat dari topic kelas.
  static Future<void> unsubscribeFromTopic() async {
    await _messaging.unsubscribeFromTopic('kelas');

    debugPrint('[FCM] Berhasil unsubscribe dari topic kelas');
  }

  /// Simpan token pada users/{uid}.
  ///
  /// Hanya menyimpan token jika pengguna sudah login.
  static Future<void> saveTokenToFirestore({
    String? token,
  }) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      debugPrint('[FCM] User belum login, token tidak disimpan');
      return;
    }

    // Jika token tidak diberikan, ambil token perangkat.
    final fcmToken = token ?? await _messaging.getToken();

    if (fcmToken == null || fcmToken.isEmpty) {
      debugPrint('[FCM] Token kosong');
      return;
    }

    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .set(
      {
        'uid': user.uid,
        'email': user.email,
        'fcmToken': fcmToken,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );

    debugPrint('[FCM] Token tersimpan ke Firestore');
  }

  static Future<void> _showForegroundNotification(
      RemoteMessage message) async {
    debugPrint(
      '[FCM] Foreground: ${message.notification?.title}',
    );

    final notification = message.notification;

    if (notification == null) return;

    await _localNotif.show(
      id: notification.hashCode,
      title: notification.title,
      body: notification.body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.max,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
      ),
      payload: jsonEncode(_messageToMap(message)),
    );
  }

  static Map<String, dynamic> _messageToMap(
      RemoteMessage message) {
    return {
      'title': message.notification?.title ?? '-',
      'body': message.notification?.body ?? '-',
      ...message.data,
    };
  }

  static void _openDetail(Map<String, dynamic> data) {
    void push() {
      navigatorKey.currentState?.push(
        MaterialPageRoute(
          builder: (_) => NotificationDetailScreen(
            data: data,
          ),
        ),
      );
    }

    if (navigatorKey.currentState != null) {
      push();
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        push();
      });
    }
  }
}