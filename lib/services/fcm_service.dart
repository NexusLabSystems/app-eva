import 'app_firestore.dart';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:url_launcher/url_launcher.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('[FCM Background] ${message.notification?.title}');
}

class FCMService {
  FCMService._();
  static final FCMService instance = FCMService._();

  final _fcm = FirebaseMessaging.instance;
  final _localNotifs = FlutterLocalNotificationsPlugin();

  static const _channelId   = 'alerta_panico_channel';
  static const _channelName = 'Alertas de Pânico';
  static const _channelDesc = 'Notificações urgentes de botão de pânico';

  // ── Inicialização principal ───────────────────────────────────────────────
  Future<void> init() async {
    // 1. Registra handler de background
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    // 2. Pede permissão
    await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      criticalAlert: true,
    );

    // 3. Canal Android com som de alarme
    await _setupAndroidChannel();

    // 4. flutter_local_notifications
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await _localNotifs.initialize(
      const InitializationSettings(android: androidInit, iOS: iosInit),
      onDidReceiveNotificationResponse: _onNotifTapped,
    );

    // 5. Foreground
    FirebaseMessaging.onMessage.listen(_handleForeground);

    // 6. App estava terminado — usuário tocou na notificação
    final initial = await _fcm.getInitialMessage();
    if (initial != null) {
      await _abrirMapa(initial.data);
    }

    // 7. App estava em background — usuário tocou na notificação
    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      _abrirMapa(message.data);
    });
  }

  // ── Canal Android ─────────────────────────────────────────────────────────
  Future<void> _setupAndroidChannel() async {
    final channel = AndroidNotificationChannel(
      _channelId,
      _channelName,
      description: _channelDesc,
      importance: Importance.max,
      playSound: true,
      sound: const RawResourceAndroidNotificationSound('alarme'),
      enableVibration: true,
      vibrationPattern: Int64List.fromList([0, 500, 200, 500, 200, 500]),
      enableLights: true,
      ledColor: const Color(0xFFD42B2B),
    );

    await _localNotifs
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }

  // ── Foreground: exibe notificação local com som ───────────────────────────
  Future<void> _handleForeground(RemoteMessage message) async {
    final notif = message.notification;
    if (notif == null) return;

    final data = message.data;

    await _localNotifs.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      notif.title ?? '🆘 ALERTA DE PÂNICO',
      notif.body  ?? 'Uma assistida acionou o botão de socorro.',
      NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDesc,
          importance: Importance.max,
          priority: Priority.max,
          playSound: true,
          sound: const RawResourceAndroidNotificationSound('alarme'),
          enableVibration: true,
          vibrationPattern: Int64List.fromList([0, 500, 200, 500, 200, 500]),
          color: const Color(0xFFD42B2B),
          icon: '@mipmap/ic_launcher',
          styleInformation: BigTextStyleInformation(
            _buildBody(data, notif.body),
          ),
          fullScreenIntent: true,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
          interruptionLevel: InterruptionLevel.critical,
        ),
      ),
      payload: jsonEncode(data),
    );
  }

  String _buildBody(Map<String, dynamic> data, String? fallback) {
    final nome = data['nomeAssistida'] ?? '';
    final lat  = data['latitude'];
    final lng  = data['longitude'];
    final prec = data['precisaoMetros'];

    var body = nome.isNotEmpty ? '👤 $nome' : (fallback ?? '');
    if (lat != null && lat.toString().isNotEmpty) {
      body += '\n📍 Lat: $lat, Lng: $lng';
      if (prec != null && prec.toString().isNotEmpty) body += ' (±${prec}m)';
    }
    return body;
  }

  // ── Toque na notificação local (foreground) ───────────────────────────────
  void _onNotifTapped(NotificationResponse? response) async {
    if (response?.payload == null) return;
    try {
      final data = jsonDecode(response!.payload!) as Map<String, dynamic>;
      await _abrirMapa(data);
    } catch (e) {
      debugPrint('[FCM] Erro ao abrir mapa: $e');
    }
  }

  // ── Abre Google Maps com rota até as coordenadas ──────────────────────────
  Future<void> _abrirMapa(Map<String, dynamic> data) async {
    final lat = data['latitude'];
    final lng = data['longitude'];

    if (lat == null || lat.toString().isEmpty) return;

    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=driving',
    );

    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint('[FCM] Erro ao abrir mapa: $e');
    }
  }

  // ── Salva o token FCM no Firestore ────────────────────────────────────────
  Future<void> saveTokenForCurrentUser() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    try {
      final token = await _fcm.getToken();
      if (token == null) return;

      await AppFirestore.instance
          .collection('users')
          .doc(uid)
          .update({
            'fcmToken': token,
            'fcmUpdatedAt': FieldValue.serverTimestamp(),
          });

      debugPrint('[FCM] Token salvo: ${token.substring(0, 20)}...');
    } catch (e) {
      debugPrint('[FCM] Erro ao salvar token: $e');
    }

    // Atualiza token quando o FCM gera um novo
    _fcm.onTokenRefresh.listen((newToken) async {
      final currentUid = FirebaseAuth.instance.currentUser?.uid;
      if (currentUid == null) return;
      await AppFirestore.instance
          .collection('users')
          .doc(currentUid)
          .update({
            'fcmToken': newToken,
            'fcmUpdatedAt': FieldValue.serverTimestamp(),
          });
    });
  }
}