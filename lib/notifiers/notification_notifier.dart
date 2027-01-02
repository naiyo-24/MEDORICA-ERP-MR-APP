import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../models/notification.dart';
import '../services/notification/notification_services.dart';

class NotificationState {
  final bool isLoading;
  final List<NotificationModel> notifications;
  final String? error;

  const NotificationState({
    this.isLoading = false,
    this.notifications = const [],
    this.error,
  });

  NotificationState copyWith({
    bool? isLoading,
    List<NotificationModel>? notifications,
    String? error,
  }) {
    return NotificationState(
      isLoading: isLoading ?? this.isLoading,
      notifications: notifications ?? this.notifications,
      error: error,
    );
  }
}

class NotificationNotifier extends StateNotifier<NotificationState> {
  NotificationNotifier(this._notificationServices)
    : super(const NotificationState());

  final NotificationServices _notificationServices;
  String? _activemrId;
  WebSocketChannel? _wsChannel;
  StreamSubscription<dynamic>? _wsSubscription;
  Timer? _reconnectTimer;
  int _reconnectAttempts = 0;
  bool _disposed = false;

  Future<void> syncAsm(String? mrId) async {
    final nextmrId = mrId?.trim();
    if (nextmrId == null || nextmrId.isEmpty) {
      _activemrId = null;
      _disconnectWebSocket();
      state = const NotificationState();
      return;
    }

    if (_activemrId == nextmrId &&
        (state.notifications.isNotEmpty || state.isLoading)) {
      _connectWebSocket();
      return;
    }

    _activemrId = nextmrId;
    _connectWebSocket();
    await loadNotifications();
  }

  Future<void> loadNotifications({bool forceRefresh = false}) async {
    if (_activemrId == null || _activemrId!.isEmpty) {
      state = const NotificationState();
      return;
    }

    if (!forceRefresh &&
        state.notifications.isNotEmpty &&
        !state.isLoading &&
        state.error == null) {
      return;
    }

    state = state.copyWith(isLoading: true, error: null);

    try {
      final notifications = await _notificationServices.fetchAsmNotifications();
      state = state.copyWith(
        isLoading: false,
        notifications: notifications,
        error: null,
      );
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        notifications: forceRefresh ? state.notifications : const [],
        error: _readErrorMessage(error),
      );
    }
  }

  void markAsRead(String notificationId) {
    state = state.copyWith(
      notifications: [
        for (final notification in state.notifications)
          if (notification.id == notificationId)
            notification.copyWith(isRead: true)
          else
            notification,
      ],
    );
  }

  void markAllAsRead() {
    state = state.copyWith(
      notifications: [
        for (final notification in state.notifications)
          notification.copyWith(isRead: true),
      ],
    );
  }

  void deleteNotification(String notificationId) {
    state = state.copyWith(
      notifications: state.notifications
          .where((notification) => notification.id != notificationId)
          .toList(),
    );
  }

  void addNotification(NotificationModel notification) {
    final String incomingId = notification.id.trim();
    if (incomingId.isNotEmpty) {
      final int existingIndex = state.notifications.indexWhere(
        (existing) => existing.id.trim() == incomingId,
      );
      if (existingIndex != -1) {
        final existing = state.notifications[existingIndex];
        final updated = notification.copyWith(
          isRead: existing.isRead || notification.isRead,
        );
        final updatedList = [...state.notifications];
        updatedList[existingIndex] = updated;
        state = state.copyWith(notifications: updatedList);
        return;
      }
    }

    state = state.copyWith(
      notifications: [notification, ...state.notifications],
    );
  }

  void _connectWebSocket() {
    if (_disposed || _activemrId == null || _activemrId!.isEmpty) {
      return;
    }
    if (_wsChannel != null) {
      return;
    }

    _reconnectTimer?.cancel();
    _reconnectTimer = null;

    try {
      final channel = _notificationServices.connectMrNotificationsWebSocket();
      _wsChannel = channel;
      _wsSubscription = channel.stream.listen(
        _handleWebSocketMessage,
        onError: (Object error) {
          if (kDebugMode) {
            debugPrint('Notification WebSocket error: $error');
          }
          _cleanupSocket();
          _scheduleReconnect();
        },
        onDone: () {
          _cleanupSocket();
          _scheduleReconnect();
        },
        cancelOnError: true,
      );
    } catch (error) {
      if (kDebugMode) {
        debugPrint('Notification WebSocket connect failed: $error');
      }
      _cleanupSocket();
      _scheduleReconnect();
    }
  }

  void _handleWebSocketMessage(dynamic rawMessage) {
    _reconnectAttempts = 0;

    Map<String, dynamic>? payload;
    if (rawMessage is String) {
      final trimmed = rawMessage.trim();
      if (trimmed.isEmpty) return;
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is Map<String, dynamic>) {
          payload = decoded;
        }
      } catch (_) {
        return;
      }
    } else if (rawMessage is Map<String, dynamic>) {
      payload = rawMessage;
    } else if (rawMessage is Map) {
      payload = Map<String, dynamic>.from(rawMessage);
    }

    if (payload == null) return;

    final dynamic nested = payload['data'];
    final Map<String, dynamic> notificationJson =
        nested is Map<String, dynamic> && !payload.containsKey('title')
        ? nested
        : payload;

    if (!notificationJson.containsKey('id') &&
        !notificationJson.containsKey('title')) {
      return;
    }

    final notification = NotificationModel.fromJson(notificationJson);
    addNotification(notification);
  }

  void _scheduleReconnect() {
    if (_disposed || _activemrId == null || _activemrId!.isEmpty) {
      return;
    }
    if (_reconnectTimer?.isActive ?? false) {
      return;
    }

    final int delaySeconds = math.min(
      30,
      2 * math.pow(2, math.min(_reconnectAttempts, 4)).toInt(),
    );
    _reconnectAttempts += 1;

    _reconnectTimer = Timer(Duration(seconds: delaySeconds), () {
      _reconnectTimer = null;
      _connectWebSocket();
    });
  }

  void _cleanupSocket() {
    unawaited(_wsSubscription?.cancel());
    _wsSubscription = null;
    final channel = _wsChannel;
    _wsChannel = null;
    if (channel != null) {
      unawaited(channel.sink.close());
    }
  }

  void _disconnectWebSocket() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _reconnectAttempts = 0;
    _cleanupSocket();
  }

  @override
  void dispose() {
    _disposed = true;
    _disconnectWebSocket();
    super.dispose();
  }

  int getUnreadCount() {
    return state.notifications
        .where((notification) => !notification.isRead)
        .length;
  }

  void clearError() {
    state = state.copyWith(error: null);
  }

  String _readErrorMessage(Object error) {
    final message = error.toString();
    if (message.startsWith('Exception: ')) {
      return message.substring('Exception: '.length);
    }

    return message;
  }
}
