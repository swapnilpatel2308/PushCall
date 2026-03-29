import 'dart:convert';

import 'package:flutter/material.dart';

import '../screens/incoming_call_screen.dart';
import 'payload_history_service.dart';

class FakeCallRouter {
  FakeCallRouter._();

  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  static final List<_PendingCall> _pendingCalls = <_PendingCall>[];
  static bool _showing = false;
  static bool _flushScheduled = false;

  /// Handles alarm payload from native launch / cold start. Retries until [Navigator] is ready.
  static void handleNotificationPayload(String payload) {
    try {
      final map = jsonDecode(payload) as Map<String, dynamic>;
      if (map['type']?.toString() != 'fake_call') return;

      final callerName = map['callerName']?.toString() ?? 'Unknown';
      final message = map['message']?.toString() ?? '';
      final source = map['source']?.toString();
      final fcmData = map['fcmData'] is Map<String, dynamic>
          ? map['fcmData'] as Map<String, dynamic>
          : map['fcmData'] is Map
              ? Map<String, dynamic>.from(map['fcmData'] as Map)
              : <String, dynamic>{};

      if (source == 'fcm') {
        PayloadHistoryService.add(
          callerName: callerName,
          message: message,
          rawPayload: payload,
          originalFcmData: fcmData,
        );
      }

      _pendingCalls.add(
        _PendingCall(
          callerName: callerName,
          message: message,
        ),
      );
      _scheduleFlush();
    } catch (_) {
      // ignore malformed payload
    }
  }

  static void _scheduleFlush() {
    if (_flushScheduled) return;
    _flushScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _flushScheduled = false;
      _flushPendingCalls();
    });
  }

  static void showIncomingCall({
    required String callerName,
    required String message,
  }) {
    _pendingCalls.add(
      _PendingCall(
        callerName: callerName,
        message: message,
      ),
    );
    _flushPendingCalls();
  }

  static void _flushPendingCalls() {
    if (_showing || _pendingCalls.isEmpty) return;
    final navigator = navigatorKey.currentState;
    final overlay = navigator?.overlay;
    if (navigator == null || overlay == null) {
      Future<void>.delayed(
        const Duration(milliseconds: 50),
        _flushPendingCalls,
      );
      return;
    }

    final nextCall = _pendingCalls.removeAt(0);
    _showing = true;
    navigator
        .push<void>(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => IncomingCallScreen(
          callerName: nextCall.callerName,
          message: nextCall.message,
        ),
      ),
    )
        .whenComplete(() {
      _showing = false;
      _flushPendingCalls();
    });
  }
}

class _PendingCall {
  const _PendingCall({
    required this.callerName,
    required this.message,
  });

  final String callerName;
  final String message;
}
