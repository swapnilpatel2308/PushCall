import 'package:flutter/services.dart';

import 'fake_call_router.dart';

/// Android-only: schedules [AlarmManager] to start [MainActivity] with a JSON
/// payload extra — no notification; the app shows the incoming-call screen.
class NativeAlarmService {
  NativeAlarmService._();

  static const MethodChannel _channel =
      MethodChannel('com.example.fakecall.fake_call_app/alarm');

  /// Call once at app startup so alarm / [onNewIntent] payloads reach Flutter
  /// even when the activity was already resumed (no lifecycle transition).
  static void registerPayloadListener() {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onNewPayload') {
        final p = call.arguments as String?;
        if (p != null && p.isNotEmpty) {
          FakeCallRouter.handleNotificationPayload(p);
        }
      }
    });
  }

  static Future<void> consumeInitialPayload() async {
    final payload =
        await _channel.invokeMethod<String>('consumeInitialPayload');
    if (payload != null && payload.isNotEmpty) {
      FakeCallRouter.handleNotificationPayload(payload);
    }
  }

  static Future<void> schedule(Duration delay, String payloadJson) async {
    await _channel.invokeMethod<void>('scheduleAlarm', <String, dynamic>{
      'delayMs': delay.inMilliseconds,
      'payload': payloadJson,
    });
  }

  static Future<void> cancel() async {
    await _channel.invokeMethod<void>('cancelAlarm');
  }

  static Future<bool> canScheduleExactAlarms() async {
    final allowed =
        await _channel.invokeMethod<bool>('canScheduleExactAlarms');
    return allowed ?? false;
  }

  static Future<void> openExactAlarmSettings() async {
    await _channel.invokeMethod<void>('openExactAlarmSettings');
  }

  static Future<bool> canUseFullScreenIntent() async {
    final allowed =
        await _channel.invokeMethod<bool>('canUseFullScreenIntent');
    return allowed ?? true;
  }

  static Future<void> openFullScreenIntentSettings() async {
    await _channel.invokeMethod<void>('openFullScreenIntentSettings');
  }

  static Future<bool> isIgnoringBatteryOptimizations() async {
    final allowed =
        await _channel.invokeMethod<bool>('isIgnoringBatteryOptimizations');
    return allowed ?? true;
  }

  static Future<void> openBatteryOptimizationSettings() async {
    await _channel.invokeMethod<void>('openBatteryOptimizationSettings');
  }
}
