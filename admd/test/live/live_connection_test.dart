import 'dart:async';

import 'package:admd/live/live_connection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class MockChannel extends Mock implements WebSocketChannel {}

class TestSink extends Fake implements WebSocketSink {
  TestSink(this.onClose);
  final void Function() onClose;
  final List<dynamic> sent = [];

  @override
  void add(dynamic data) => sent.add(data);

  @override
  Future<void> close([int? closeCode, String? closeReason]) async => onClose();
}

class SocketFixture {
  SocketFixture() {
    when(() => channel.stream).thenAnswer((_) => incoming.stream);
    when(() => channel.ready).thenAnswer((_) => ready.future);
    sink = TestSink(() {
      closed = true;
      canceledBeforeClose = !incoming.hasListener;
    });
    when(() => channel.sink).thenReturn(sink);
  }
  final channel = MockChannel();
  late final TestSink sink;
  final incoming = StreamController<dynamic>();
  final ready = Completer<void>();
  bool closed = false;
  bool canceledBeforeClose = false;

  void dispose() => unawaited(incoming.close());
}

void main() {
  final uri = Uri.parse('ws://localhost:8080/echo');

  Future<void> finishCleanup(WidgetTester tester) async {
    // Stream cancellation can complete on the real event queue rather than the
    // widget test's fake clock. Wait for it before asserting sink closure.
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  }

  testWidgets('Waits for handshake, sends once, and bounds incoming history', (
    tester,
  ) async {
    final socket = SocketFixture();
    final connection = LiveConnection(
      uri: uri,
      maxMessages: 2,
      connect: (_) => socket.channel,
    );
    final connecting = connection.connect();
    expect(connection.status, LiveStatus.connecting);
    expect(connection.send('not ready'), isFalse);
    socket.ready.complete();
    await tester.pump();
    await connecting;
    expect(connection.status, LiveStatus.live);
    expect(connection.send(' hello '), isTrue);
    expect(socket.sink.sent, ['hello']);
    expect(connection.messages, isEmpty);
    socket.incoming.add('hello');
    socket.incoming.add('second');
    socket.incoming.add([116, 104, 105, 114, 100]);
    await tester.pump();
    expect(connection.messages, ['second', 'third']);
    expect(connection.send('   '), isFalse);
    connection.dispose();
    await tester.pump();
    await finishCleanup(tester);
    expect(socket.closed, isTrue);
    expect(socket.canceledBeforeClose, isTrue);
    socket.dispose();
  });

  testWidgets(
    'Handshake failure retries once and preserves history across reconnect',
    (tester) async {
      final first = SocketFixture();
      final second = SocketFixture();
      var attempts = 0;
      final connection = LiveConnection(
        uri: uri,
        connect: (_) => attempts++ == 0 ? first.channel : second.channel,
      );
      unawaited(connection.connect());
      first.ready.completeError(StateError('Handshake rejected'));
      first.incoming.addError(StateError('Stream rejected'));
      await tester.pump();
      expect(connection.status, LiveStatus.disconnected);
      await finishCleanup(tester);
      expect(first.closed, isTrue);
      await tester.pump(const Duration(seconds: 2));
      expect(attempts, 2);
      second.ready.complete();
      await tester.pump();
      expect(connection.status, LiveStatus.live);
      second.incoming.add('after recovery');
      await tester.pump();
      expect(connection.messages, ['after recovery']);
      connection.dispose();
      await tester.pump();
      first.dispose();
      second.dispose();
    },
  );

  testWidgets('Disconnect recovers automatically and keeps received messages', (
    tester,
  ) async {
    final first = SocketFixture();
    final second = SocketFixture();
    var attempts = 0;
    final connection = LiveConnection(
      uri: uri,
      connect: (_) => attempts++ == 0 ? first.channel : second.channel,
    );
    unawaited(connection.connect());
    first.ready.complete();
    await tester.pump();
    first.incoming.add('before disconnect');
    await tester.pump();
    unawaited(first.incoming.close());
    await tester.pump();
    expect(connection.status, LiveStatus.disconnected);
    expect(connection.send('offline'), isFalse);
    await tester.pump(const Duration(seconds: 2));
    second.ready.complete();
    await tester.pump();
    expect(connection.status, LiveStatus.live);
    second.incoming.add('after reconnect');
    await tester.pump();
    expect(connection.messages, ['before disconnect', 'after reconnect']);
    connection.dispose();
    await tester.pump();
    second.dispose();
  });

  testWidgets('Timeout closes the socket and late readiness cannot revive it', (
    tester,
  ) async {
    final socket = SocketFixture();
    final connection = LiveConnection(uri: uri, connect: (_) => socket.channel);
    unawaited(connection.connect());
    await tester.pump(const Duration(seconds: 8));
    expect(connection.status, LiveStatus.disconnected);
    await finishCleanup(tester);
    expect(socket.closed, isTrue);
    socket.ready.complete();
    await tester.pump();
    expect(connection.status, LiveStatus.disconnected);
    connection.dispose();
    await tester.pump(const Duration(seconds: 20));
    socket.dispose();
  });

  testWidgets('Disposal cancels retries and ignores a pending handshake', (
    tester,
  ) async {
    final socket = SocketFixture();
    var attempts = 0;
    final connection = LiveConnection(
      uri: uri,
      connect: (_) {
        attempts++;
        return socket.channel;
      },
    );
    var updates = 0;
    connection.addListener(() => updates++);
    unawaited(connection.connect());
    connection.dispose();
    final before = updates;
    socket.ready.completeError(StateError('Late handshake failure'));
    await tester.pump(const Duration(seconds: 20));
    expect(updates, before);
    expect(attempts, 1);
    await finishCleanup(tester);
    expect(socket.closed, isTrue);
    expect(socket.canceledBeforeClose, isTrue);
    socket.dispose();
  });
}
