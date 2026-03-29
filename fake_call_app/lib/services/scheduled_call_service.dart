import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

import 'native_alarm_service.dart';

/// Builds JSON payloads and schedules native Android alarms that relaunch the
/// activity with extras (no notification — full incoming-call UI).
class ScheduledCallService {
  ScheduledCallService._();

  static Future<void> init() async {}

  static String _payload(String callerName, String message) {
    return jsonEncode(<String, String>{
      'type': 'fake_call',
      'callerName': callerName,
      'message': message,
    });
  }

  static Future<void> scheduleIn({
    required Duration delay,
    required String callerName,
    required String message,
  }) async {
    await cancelScheduled();
    final json = _payload(callerName, message);
    await NativeAlarmService.schedule(delay, json);
    if (kDebugMode) {
      debugPrint(
          '[ScheduledCallService] native alarm in ${delay.inSeconds}s');
    }
  }

  static Future<void> cancelScheduled() async {
    await NativeAlarmService.cancel();
  }

  static Future<void> requestAndroidPermissions() async {
    await Permission.notification.request();
    final canSchedule = await NativeAlarmService.canScheduleExactAlarms();
    if (!canSchedule) {
      await NativeAlarmService.openExactAlarmSettings();
    }
    final canUseFullScreen = await NativeAlarmService.canUseFullScreenIntent();
    if (!canUseFullScreen) {
      await NativeAlarmService.openFullScreenIntentSettings();
    }
  }

  static Future<bool> exactAlarmAllowed() async {
    return NativeAlarmService.canScheduleExactAlarms();
  }

  static Future<bool> isBatteryOptimizationIgnored() async {
    return NativeAlarmService.isIgnoringBatteryOptimizations();
  }

  static Future<bool> fullScreenIntentAllowed() async {
    return NativeAlarmService.canUseFullScreenIntent();
  }

  static Future<void> openExactAlarmSettings() async {
    await NativeAlarmService.openExactAlarmSettings();
  }

  static Future<void> openFullScreenIntentSettings() async {
    await NativeAlarmService.openFullScreenIntentSettings();
  }

  static Future<void> openBatteryOptimizationSettings() async {
    await NativeAlarmService.openBatteryOptimizationSettings();
  }
}
