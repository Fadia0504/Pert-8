import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'package:latihan_week8/api/api_service.dart';
import 'package:latihan_week8/firebase_options.dart';
import 'package:latihan_week8/notification_detail_screen.dart';

/// Navigator global agar halaman detail notifikasi
/// dapat dibuka dari NotificationService.
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

/// Handler pesan saat aplikasi berada di background.
/// Fungsi wajib top-level dan menggunakan pragma.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  debugPrint('[FCM] Background message: ${message.messageId}');
  debugPrint('[FCM] Data: ${message.data}');
}

/// Service Firebase Cloud Messaging.
class NotificationService {
  NotificationService._();

  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  static final FlutterLocalNotificationsPlugin _localNotif =
      FlutterLocalNotificationsPlugin();

  /// [Materi 9] Siaran "ada pesan baru masuk saat aplikasi dibuka".
  /// Dashboard mendengarkan stream ini untuk memperbarui badge kotak masuk.
  static final StreamController<RemoteMessage> _foregroundController =
      StreamController<RemoteMessage>.broadcast();
  static Stream<RemoteMessage> get onForegroundMessage =>
      _foregroundController.stream;

  /// [Materi 9] Ambil FCM token HP ini (untuk didaftarkan ke backend).
  static Future<String?> getToken() async {
    try {
      return await _messaging.getToken();
    } catch (e) {
      debugPrint('[FCM] Gagal mengambil token: $e');
      return null;
    }
  }

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'high_importance_channel',
    'Notifikasi Penting',
    description: 'Channel notifikasi Firebase',
    importance: Importance.max,
  );

  static Future<void> init() async {
    // 1. Minta izin notifikasi.
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    debugPrint('[FCM] Permission: ${settings.authorizationStatus}');

    // 2. Inisialisasi local notification.
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');

    await _localNotif.initialize(
      settings: const InitializationSettings(
        android: androidInit,
      ),
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        if (response.payload != null) {
          _openDetail(
            jsonDecode(response.payload!) as Map<String, dynamic>,
          );
        }
      },
    );

    // Buat notification channel Android.
    await _localNotif
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_channel);

    // 3. Ambil FCM token.
    try {
      final token = await _messaging.getToken();
      debugPrint('[FCM] TOKEN: $token');
    } catch (e) {
      debugPrint('[FCM] Gagal mengambil token: $e');
    }

    _messaging.onTokenRefresh.listen((newToken) async {
      debugPrint('[FCM] TOKEN BARU: $newToken');
      // [Materi 9] Token berganti → beri tahu backend (jika sedang login)
      if (FirebaseAuth.instance.currentUser != null) {
        try {
          await ApiService.registerDevice(newToken);
        } on ApiException catch (e) {
          debugPrint('[API] Gagal memperbarui token: $e');
        }
      }
    });

    // 4. [Materi 9] Subscribe ke topic "kelas" (kirim ke banyak device sekaligus)
    await _messaging.subscribeToTopic('kelas');

    // 5. FOREGROUND.
    FirebaseMessaging.onMessage.listen(_showForegroundNotification);

    // 6. Aplikasi dibuka dari notifikasi saat background.
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      debugPrint('[FCM] Dibuka dari background');
      _openDetail(_messageToMap(message));
    });

    // 7. Aplikasi dibuka melalui notifikasi saat terminated.
    final initialMessage = await _messaging.getInitialMessage();

    if (initialMessage != null) {
      debugPrint('[FCM] Dibuka dari terminated');
      _openDetail(_messageToMap(initialMessage));
    }

    // 8. Handle local notification yang membuka aplikasi.
    final launchDetails = await _localNotif.getNotificationAppLaunchDetails();

    final payload = launchDetails?.notificationResponse?.payload;

    if ((launchDetails?.didNotificationLaunchApp ?? false) &&
        payload != null) {
      _openDetail(
        jsonDecode(payload) as Map<String, dynamic>,
      );
    }
  }

  static Future<void> _showForegroundNotification(
      RemoteMessage message) async {
    debugPrint('[FCM] Foreground: ${message.notification?.title}');

    _foregroundController.add(message); // [Materi 9]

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

  static Map<String, dynamic> _messageToMap(RemoteMessage message) {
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