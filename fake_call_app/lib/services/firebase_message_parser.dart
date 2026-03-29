import 'dart:convert';

class FirebaseMessageParser {
  FirebaseMessageParser._();

  static String payloadFromData(
    Map<String, dynamic> data, {
    String? notificationTitle,
    String? notificationBody,
  }) {
    final callerName = _read(data, <String>[
      'callerName',
      'name',
      'title',
    ], fallback: notificationTitle);
    final message = _read(data, <String>[
      'message',
      'text',
      'body',
    ], fallback: notificationBody);

    return jsonEncode(<String, dynamic>{
      'type': 'fake_call',
      'source': 'fcm',
      'callerName': callerName.isEmpty ? 'Unknown' : callerName,
      'message': message,
      'fcmData': data,
    });
  }

  static String _read(
    Map<String, dynamic> data,
    List<String> keys, {
    String? fallback,
  }) {
    for (final key in keys) {
      final value = data[key];
      if (value != null) {
        final text = value.toString().trim();
        if (text.isNotEmpty) return text;
      }
    }
    if (fallback != null && fallback.trim().isNotEmpty) {
      return fallback.trim();
    }
    return '';
  }
}
