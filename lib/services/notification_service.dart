import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../models/message_model.dart';
import 'firestore_service.dart';

/// Handler en background (debe ser top-level).
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('FCM background: ${message.messageId}');
}

/// Servicio de notificaciones push (FCM) + locales.
class NotificationService {
  NotificationService({
    FirebaseMessaging? messaging,
    required FirestoreService firestoreService,
  })  : _messaging = messaging ?? FirebaseMessaging.instance,
        _firestore = firestoreService;

  final FirebaseMessaging _messaging;
  final FirestoreService _firestore;
  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();

  static const _androidChannel = AndroidNotificationChannel(
    'nexura_channel',
    'NEXURA Notificaciones',
    description: 'Avisos de propiedades y mensajes',
    importance: Importance.high,
  );

  Future<void> initialize({String? userId}) async {
    await _messaging.requestPermission(alert: true, badge: true, sound: true);

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings();
    await _local.initialize(
      const InitializationSettings(android: androidInit, iOS: iosInit),
    );

    await _local
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_androidChannel);

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    FirebaseMessaging.onMessage.listen(_showLocal);

    if (userId != null) {
      await syncToken(userId);
      _messaging.onTokenRefresh.listen((token) {
        _firestore.saveFcmToken(userId, token);
      });
    }
  }

  Future<void> syncToken(String userId) async {
    final token = await _messaging.getToken();
    if (token != null) {
      await _firestore.saveFcmToken(userId, token);
    }
  }

  Future<void> _showLocal(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;

    await _local.show(
      notification.hashCode,
      notification.title,
      notification.body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _androidChannel.id,
          _androidChannel.name,
          channelDescription: _androidChannel.description,
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: const DarwinNotificationDetails(),
      ),
    );
  }

  /// Crea registro in-app. En producción se dispara Cloud Function + FCM.
  Future<void> notifyNewProperty({
    required String propertyId,
    required String title,
  }) async {
    await _firestore.createNotification(
      AppNotification(
        id: '',
        title: 'Nueva propiedad',
        body: 'Se publicó: $title',
        type: 'new_property',
        propertyId: propertyId,
      ),
    );
  }

  Future<void> notifyStatusChange({
    required String propertyId,
    required String title,
    required String statusLabel,
  }) async {
    await _firestore.createNotification(
      AppNotification(
        id: '',
        title: 'Cambio de estado',
        body: '$title ahora está: $statusLabel',
        type: 'status_change',
        propertyId: propertyId,
      ),
    );
  }

  Future<void> notifyFeatured({
    required String propertyId,
    required String title,
  }) async {
    await _firestore.createNotification(
      AppNotification(
        id: '',
        title: 'Propiedad destacada',
        body: '¡$title es ahora una propiedad destacada!',
        type: 'featured',
        propertyId: propertyId,
      ),
    );
  }
}
