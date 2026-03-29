import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PayloadHistoryEntry {
  const PayloadHistoryEntry({
    required this.id,
    required this.callerName,
    required this.message,
    required this.receivedAt,
    required this.rawPayload,
    required this.originalFcmData,
    required this.isAcknowledged,
  });

  final String id;
  final String callerName;
  final String message;
  final DateTime receivedAt;
  final String rawPayload;
  final Map<String, dynamic> originalFcmData;
  final bool isAcknowledged;

  PayloadHistoryEntry copyWith({
    String? id,
    String? callerName,
    String? message,
    DateTime? receivedAt,
    String? rawPayload,
    Map<String, dynamic>? originalFcmData,
    bool? isAcknowledged,
  }) {
    return PayloadHistoryEntry(
      id: id ?? this.id,
      callerName: callerName ?? this.callerName,
      message: message ?? this.message,
      receivedAt: receivedAt ?? this.receivedAt,
      rawPayload: rawPayload ?? this.rawPayload,
      originalFcmData: originalFcmData ?? this.originalFcmData,
      isAcknowledged: isAcknowledged ?? this.isAcknowledged,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'callerName': callerName,
      'message': message,
      'receivedAt': receivedAt.toIso8601String(),
      'rawPayload': rawPayload,
      'originalFcmData': originalFcmData,
      'isAcknowledged': isAcknowledged,
    };
  }

  factory PayloadHistoryEntry.fromJson(Map<String, dynamic> map) {
    return PayloadHistoryEntry(
      id: map['id']?.toString() ?? DateTime.now().microsecondsSinceEpoch.toString(),
      callerName: map['callerName']?.toString() ?? 'Unknown',
      message: map['message']?.toString() ?? '',
      receivedAt: DateTime.tryParse(map['receivedAt']?.toString() ?? '') ??
          DateTime.now(),
      rawPayload: map['rawPayload']?.toString() ?? '',
      originalFcmData: map['originalFcmData'] is Map<String, dynamic>
          ? map['originalFcmData'] as Map<String, dynamic>
          : map['originalFcmData'] is Map
              ? Map<String, dynamic>.from(map['originalFcmData'] as Map)
              : <String, dynamic>{},
      isAcknowledged: map['isAcknowledged'] == true,
    );
  }
}

class PayloadHistoryService {
  PayloadHistoryService._();

  static const String _storageKey = 'payload_history_v1';
  static const int _maxItems = 30;

  static final ValueNotifier<List<PayloadHistoryEntry>> history =
      ValueNotifier<List<PayloadHistoryEntry>>(<PayloadHistoryEntry>[]);

  static Future<void> init() async {
    history.value = List<PayloadHistoryEntry>.unmodifiable(
      await _loadEntries(),
    );
  }

  static Future<void> add({
    required String callerName,
    required String message,
    required String rawPayload,
    required Map<String, dynamic> originalFcmData,
  }) async {
    final existing = await _loadEntries();
    final now = DateTime.now();
    final isDuplicate = existing.any(
      (item) =>
          item.rawPayload == rawPayload &&
          now.difference(item.receivedAt).inSeconds.abs() <= 10,
    );
    if (isDuplicate) {
      history.value = List<PayloadHistoryEntry>.unmodifiable(existing);
      return;
    }

    final updated = <PayloadHistoryEntry>[
      PayloadHistoryEntry(
        id: now.microsecondsSinceEpoch.toString(),
        callerName: callerName,
        message: message,
        receivedAt: now,
        rawPayload: rawPayload,
        originalFcmData: Map<String, dynamic>.from(originalFcmData),
        isAcknowledged: false,
      ),
      ...existing,
    ];

    if (updated.length > _maxItems) {
      updated.removeRange(_maxItems, updated.length);
    }

    await _saveEntries(updated);
  }

  static Future<void> markAcknowledged(String id) async {
    final existing = await _loadEntries();
    final updated = existing
        .map((item) => item.id == id
            ? item.copyWith(isAcknowledged: true)
            : item)
        .toList(growable: false);

    await _saveEntries(updated);
  }

  static Future<List<PayloadHistoryEntry>> _loadEntries() async {
    final prefs = await SharedPreferences.getInstance();
    final items = prefs.getStringList(_storageKey) ?? <String>[];
    return items
        .map(
          (item) => PayloadHistoryEntry.fromJson(
            jsonDecode(item) as Map<String, dynamic>,
          ),
        )
        .toList(growable: false);
  }

  static Future<void> _saveEntries(List<PayloadHistoryEntry> entries) async {
    final immutable = List<PayloadHistoryEntry>.unmodifiable(entries);
    history.value = immutable;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _storageKey,
      immutable
          .map((item) => jsonEncode(item.toJson()))
          .toList(growable: false),
    );
  }
}
