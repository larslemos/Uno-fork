import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:uno/services/chat_service.dart';

class MessageNotificationService {
  static final MessageNotificationService _instance =
      MessageNotificationService._internal();

  factory MessageNotificationService() => _instance;

  MessageNotificationService._internal();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  final ChatService _chatService = ChatService();
  final Map<String, Timestamp> _lastSeenUpdates = {};

  StreamSubscription<QuerySnapshot>? _conversationSub;
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notifications.initialize(settings);

    final androidPlugin = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidPlugin?.requestNotificationsPermission();

    _initialized = true;
  }

  Future<void> startListening() async {
    await init();

    final ready = await _chatService.ensureInitializedForStoredUser();
    if (!ready) {
      debugPrint('⚠️ Notificações de mensagem sem ChatService inicializado');
      return;
    }

    await _conversationSub?.cancel();
    _lastSeenUpdates.clear();
    var firstSnapshot = true;

    _conversationSub = _chatService.getConversations().listen(
      (snapshot) {
        if (firstSnapshot) {
          for (final doc in snapshot.docs) {
            final data = doc.data() as Map<String, dynamic>;
            final updatedAt = data['ultima_atualizacao'];
            if (updatedAt is Timestamp) {
              _lastSeenUpdates[doc.id] = updatedAt;
            }
          }
          firstSnapshot = false;
          return;
        }

        for (final change in snapshot.docChanges) {
          if (change.type == DocumentChangeType.removed) continue;
          _maybeNotify(change.doc);
        }
      },
      onError: (error) {
        debugPrint('❌ Erro no listener de notificações de mensagens: $error');
      },
    );
  }

  Future<void> stopListening() async {
    await _conversationSub?.cancel();
    _conversationSub = null;
    _lastSeenUpdates.clear();
  }

  void _maybeNotify(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final currentUid = _chatService.getCurrentFirebaseUid();
    final lastSenderUid = data['ultima_remetente_uid']?.toString();
    final message = data['ultima_mensagem']?.toString().trim() ?? '';
    final updatedAt = data['ultima_atualizacao'];

    if (currentUid == null ||
        lastSenderUid == null ||
        lastSenderUid == currentUid ||
        message.isEmpty ||
        updatedAt is! Timestamp) {
      return;
    }

    final previous = _lastSeenUpdates[doc.id];
    _lastSeenUpdates[doc.id] = updatedAt;
    if (previous != null && !updatedAt.toDate().isAfter(previous.toDate())) {
      return;
    }

    final senderName = _otherParticipantName(data, currentUid);
    _showMessageNotification(senderName, message);
  }

  String _otherParticipantName(Map<String, dynamic> data, String currentUid) {
    final names = data['participantes_nomes'];
    if (names is Map) {
      for (final entry in names.entries) {
        if (entry.key.toString() != currentUid) {
          return entry.value?.toString() ?? 'Nova mensagem';
        }
      }
    }
    return 'Nova mensagem';
  }

  Future<void> _showMessageNotification(String title, String body) async {
    const androidDetails = AndroidNotificationDetails(
      'mensagens',
      'Mensagens',
      channelDescription: 'Notificações de novas mensagens',
      importance: Importance.high,
      priority: Priority.high,
    );
    const iosDetails = DarwinNotificationDetails();
    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      details,
    );
  }
}
