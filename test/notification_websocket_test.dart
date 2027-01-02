import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mr_app/models/notification.dart';
import 'package:mr_app/notifiers/notification_notifier.dart';
import 'package:mr_app/services/api_url.dart';
import 'package:mr_app/services/notification/notification_services.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class _FakeWebSocketSink implements WebSocketSink {
  _FakeWebSocketSink(this._controller, {required this.onClose});

  final StreamController<dynamic> _controller;
  final Future<void> Function() onClose;

  @override
  void add(dynamic data) => _controller.add(data);

  @override
  void addError(Object error, [StackTrace? stackTrace]) =>
      _controller.addError(error, stackTrace);

  @override
  Future addStream(Stream<dynamic> stream) => _controller.addStream(stream);

  @override
  Future close([int? closeCode, String? closeReason]) async {
    await onClose();
    if (!_controller.isClosed) {
      await _controller.close();
    }
  }

  @override
  Future get done => _controller.done;
}

class _FakeWebSocketChannel extends Fake implements WebSocketChannel {
  _FakeWebSocketChannel()
    : _incoming = StreamController<dynamic>.broadcast(),
      _outgoing = StreamController<dynamic>.broadcast();

  final StreamController<dynamic> _incoming;
  final StreamController<dynamic> _outgoing;
  bool isClosed = false;

  @override
  Stream<dynamic> get stream => _incoming.stream;

  @override
  WebSocketSink get sink => _FakeWebSocketSink(
    _outgoing,
    onClose: () async {
      isClosed = true;
      if (!_incoming.isClosed) {
        await _incoming.close();
      }
    },
  );

  void emitMessage(Map<String, dynamic> json) {
    _incoming.add(jsonEncode(json));
  }
}

class _FakeNotificationServices extends NotificationServices {
  _FakeNotificationServices({required this.onConnect})
    : super(dio: Dio(BaseOptions(baseUrl: 'http://localhost')));

  final WebSocketChannel Function() onConnect;

  @override
  Future<List<NotificationModel>> fetchAsmNotifications() async {
    return const [];
  }

  @override
  WebSocketChannel connectMrNotificationsWebSocket() => onConnect();
}

void main() {
  test('ApiUrl derives WebSocket URL for MR audience', () {
    expect(
      ApiUrl.wsBaseUrl.startsWith('ws://') ||
          ApiUrl.wsBaseUrl.startsWith('wss://'),
      isTrue,
    );
    expect(
      ApiUrl.notificationsWsMrUrl,
      equals('${ApiUrl.wsBaseUrl}/notifications/ws?audience=mr'),
    );
  });

  test(
    'NotificationNotifier receives, deduplicates, and disconnects on logout',
    () async {
      final fakeChannels = <_FakeWebSocketChannel>[];
      final services = _FakeNotificationServices(
        onConnect: () {
          final channel = _FakeWebSocketChannel();
          fakeChannels.add(channel);
          return channel;
        },
      );

      final notifier = NotificationNotifier(services);
      await notifier.syncAsm('MR001');

      expect(fakeChannels, hasLength(1));

      fakeChannels.first.emitMessage({
        'id': 'n-1',
        'title': 'Target Updated',
        'sub_title': 'Monthly target updated for MR001',
        'audience': 'mr',
        'created_at': '2027-01-02T10:00:00Z',
        'updated_at': '2027-01-02T10:00:00Z',
      });

      await Future<void>.delayed(Duration.zero);

      expect(notifier.state.notifications, hasLength(1));
      expect(notifier.state.notifications.first.id, 'n-1');
      expect(notifier.state.notifications.first.title, 'Target Updated');
      expect(
        notifier.state.notifications.first.subTitle,
        'Monthly target updated for MR001',
      );
      expect(notifier.state.notifications.first.audience, 'mr');
      expect(notifier.getUnreadCount(), 1);

      // Duplicate ID should deduplicate instead of adding a second entry.
      fakeChannels.first.emitMessage({
        'id': 'n-1',
        'title': 'Target Updated Again',
        'sub_title': 'Updated subtitle',
        'audience': 'mr',
        'created_at': '2027-01-02T10:01:00Z',
        'updated_at': '2027-01-02T10:01:00Z',
      });

      await Future<void>.delayed(Duration.zero);
      expect(notifier.state.notifications, hasLength(1));
      expect(notifier.state.notifications.first.title, 'Target Updated Again');

      // Second unique notification should prepend to top.
      fakeChannels.first.emitMessage({
        'id': 'n-2',
        'title': 'New Order',
        'sub_title': 'Order #123 created',
        'audience': 'mr',
        'created_at': '2027-01-02T10:02:00Z',
        'updated_at': '2027-01-02T10:02:00Z',
      });

      await Future<void>.delayed(Duration.zero);
      expect(notifier.state.notifications, hasLength(2));
      expect(notifier.state.notifications.first.id, 'n-2');
      expect(notifier.getUnreadCount(), 2);

      // Logout clears state and closes WebSocket.
      await notifier.syncAsm(null);
      expect(fakeChannels.first.isClosed, isTrue);
      expect(notifier.state.notifications, isEmpty);
      expect(notifier.getUnreadCount(), 0);

      notifier.dispose();
    },
  );
}
