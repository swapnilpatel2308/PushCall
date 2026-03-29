import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class TokenSenderConfig {
  const TokenSenderConfig({
    required this.url,
    required this.username,
    required this.password,
  });

  final String url;
  final String username;
  final String password;
}

class AcknowledgeConfig {
  const AcknowledgeConfig({
    required this.url,
    required this.username,
    required this.password,
  });

  final String url;
  final String username;
  final String password;
}

class TokenSenderService {
  TokenSenderService._();

  static const String _urlKey = 'token_sender_url';
  static const String _usernameKey = 'token_sender_username';
  static const String _passwordKey = 'token_sender_password';
  static const String _ackUrlKey = 'ack_url';
  static const String _ackUsernameKey = 'ack_username';
  static const String _ackPasswordKey = 'ack_password';

  static Future<TokenSenderConfig> loadConfig() async {
    final prefs = await SharedPreferences.getInstance();
    return TokenSenderConfig(
      url: prefs.getString(_urlKey) ?? '',
      username: prefs.getString(_usernameKey) ?? '',
      password: prefs.getString(_passwordKey) ?? '',
    );
  }

  static Future<void> saveConfig(TokenSenderConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_urlKey, config.url);
    await prefs.setString(_usernameKey, config.username);
    await prefs.setString(_passwordKey, config.password);
  }

  static Future<AcknowledgeConfig> loadAcknowledgeConfig() async {
    final prefs = await SharedPreferences.getInstance();
    return AcknowledgeConfig(
      url: prefs.getString(_ackUrlKey) ?? '',
      username: prefs.getString(_ackUsernameKey) ?? '',
      password: prefs.getString(_ackPasswordKey) ?? '',
    );
  }

  static Future<void> saveAcknowledgeConfig(AcknowledgeConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_ackUrlKey, config.url);
    await prefs.setString(_ackUsernameKey, config.username);
    await prefs.setString(_ackPasswordKey, config.password);
  }

  static Future<String> sendToken({
    required String url,
    required String username,
    required String password,
    required String token,
  }) async {
    final uri = Uri.parse(url);
    final auth = base64Encode(utf8.encode('$username:$password'));

    final response = await http.post(
      uri,
      headers: <String, String>{
        'Content-Type': 'application/json',
        'Authorization': 'Basic $auth',
      },
      body: jsonEncode(<String, String>{
        'token': token,
      }),
    );

    return 'Sent token. HTTP ${response.statusCode}';
  }

  static Future<int> sendAcknowledgement({
    required String url,
    required String username,
    required String password,
    required Map<String, dynamic> originalFcmData,
  }) async {
    final uri = Uri.parse(url);
    final auth = base64Encode(utf8.encode('$username:$password'));

    final response = await http.post(
      uri,
      headers: <String, String>{
        'Content-Type': 'application/json',
        'Authorization': 'Basic $auth',
      },
      body: jsonEncode(<String, dynamic>{
        ...originalFcmData,
        'acknowledge': true,
      }),
    );

    return response.statusCode;
  }
}
