import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'fake_call_router.dart';
import 'firebase_message_parser.dart';

class FirebaseMessagingService {
  FirebaseMessagingService._();

  static final ValueNotifier<String?> token = ValueNotifier<String?>(null);

  static Future<void> init() async {
    await FirebaseMessaging.instance.setAutoInitEnabled(true);
    await FirebaseMessaging.instance.requestPermission();

    final currentToken = await FirebaseMessaging.instance.getToken();
    token.value = currentToken;

    FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
      token.value = newToken;
    });

    FirebaseMessaging.onMessage.listen((message) {
      final payload = _payloadFromMessage(message);
      FakeCallRouter.handleNotificationPayload(payload);
    });

    final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) {
      final payload = _payloadFromMessage(initialMessage);
      FakeCallRouter.handleNotificationPayload(payload);
    }

    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      final payload = _payloadFromMessage(message);
      FakeCallRouter.handleNotificationPayload(payload);
    });
  }

  static String _payloadFromMessage(RemoteMessage message) {
    return FirebaseMessageParser.payloadFromData(
      message.data,
      notificationTitle: message.notification?.title,
      notificationBody: message.notification?.body,
    );
  }
}
