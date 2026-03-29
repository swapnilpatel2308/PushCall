import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'services/firebase_message_parser.dart';
import 'services/firebase_messaging_service.dart';
import 'services/native_alarm_service.dart';
import 'services/payload_history_service.dart';
import 'services/scheduled_call_service.dart';

@pragma('vm:entry-point')
Future<void> _firebaseBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  final payload = FirebaseMessageParser.payloadFromData(
    message.data,
    notificationTitle: message.notification?.title,
    notificationBody: message.notification?.body,
  );

  final data = Map<String, dynamic>.from(message.data);
  final callerName = (data['callerName'] ?? data['name'] ?? data['title'] ?? message.notification?.title ?? 'Unknown')
      .toString()
      .trim();
  final text = (data['message'] ?? data['text'] ?? data['body'] ?? message.notification?.body ?? '')
      .toString()
      .trim();

  await PayloadHistoryService.add(
    callerName: callerName.isEmpty ? 'Unknown' : callerName,
    message: text,
    rawPayload: payload,
    originalFcmData: data,
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  FirebaseMessaging.onBackgroundMessage(_firebaseBackgroundHandler);
  NativeAlarmService.registerPayloadListener();
  await PayloadHistoryService.init();
  await FirebaseMessagingService.init();
  await ScheduledCallService.init();
  runApp(const FakeCallApp());
  await NativeAlarmService.consumeInitialPayload();
}
