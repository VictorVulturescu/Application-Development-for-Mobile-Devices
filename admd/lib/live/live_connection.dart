import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/io.dart';
import 'package:web_socket_channel/status.dart' as ws_status;
import 'package:web_socket_channel/web_socket_channel.dart';

enum LiveStatus { connecting, live, disconnected }

WebSocketChannel openLiveChannel(Uri uri) => IOWebSocketChannel.connect(
  uri,
  connectTimeout: const Duration(seconds: 8),
  // Detect a lost network even when no messages are being sent.
  pingInterval: const Duration(seconds: 5),
);

class LiveConnection extends ChangeNotifier {
  LiveConnection({
    required this.uri,
    this.maxMessages = 100,
    this.retryDelay = const Duration(seconds: 2),
    this.handshakeTimeout = const Duration(seconds: 8),
    WebSocketChannel Function(Uri)? connect,
  }) : assert(maxMessages > 0),
       _open = connect ?? openLiveChannel;

  final Uri uri;
  final int maxMessages;
  final Duration retryDelay;
  final Duration handshakeTimeout;
  final WebSocketChannel Function(Uri) _open;
  final List<String> _messages = [];
  List<String> get messages => List.unmodifiable(_messages);
  LiveStatus get status => _status;
  LiveStatus _status = LiveStatus.disconnected;
  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  Timer? _retry;
  Timer? _handshake;
  int _generation = 0;
  bool _disposed = false;

  Future<void> connect() async {
    if (_disposed) return;
    final generation = ++_generation;
    _retry?.cancel();
    _release();
    _status = LiveStatus.connecting;
    notifyListeners();
    try {
      final channel = _open(uri);
      _channel = channel;
      _subscription = channel.stream.listen(
        (message) {
          if (!_active(generation)) return;
          _messages.add(
            message is List<int>
                ? utf8.decode(message, allowMalformed: true)
                : message.toString(),
          );
          if (_messages.length > maxMessages) {
            _messages.removeRange(0, _messages.length - maxMessages);
          }
          notifyListeners();
        },
        onError: (Object error, StackTrace stack) => _disconnected(generation),
        onDone: () => _disconnected(generation),
      );
      // connect returns before the handshake finishes. Handle ready separately
      // from stream errors, and ignore completions from a previous connection.
      _handshake = Timer(handshakeTimeout, () => _disconnected(generation));
      await channel.ready;
      if (!_active(generation)) return;
      _handshake?.cancel();
      _status = LiveStatus.live;
      notifyListeners();
    } catch (_) {
      _disconnected(generation);
    }
  }

  bool _active(int generation) => !_disposed && generation == _generation;

  void _disconnected(int generation) {
    if (!_active(generation)) return;
    ++_generation;
    _release();
    _status = LiveStatus.disconnected;
    notifyListeners();
    _retry?.cancel();
    _retry = Timer(retryDelay, () => unawaited(connect()));
  }

  bool send(String text) {
    final message = text.trim();
    if (_disposed || _status != LiveStatus.live || message.isEmpty) {
      return false;
    }
    try {
      _channel!.sink.add(message);
      // Only incoming echoes appear in history; no optimistic duplicate row.
      return true;
    } catch (_) {
      _disconnected(_generation);
      return false;
    }
  }

  void _release() {
    _handshake?.cancel();
    final subscription = _subscription;
    final channel = _channel;
    _subscription = null;
    _channel = null;
    // Cancel incoming events before closing the socket, including on dispose.
    unawaited(() async {
      try {
        await subscription?.cancel();
      } catch (_) {
        // Continue closing the transport even if subscription cleanup fails.
      } finally {
        try {
          await channel?.sink.close(ws_status.goingAway);
        } catch (_) {
          // A failed handshake or lost network can also make close fail.
        }
      }
    }());
  }

  @override
  void dispose() {
    _disposed = true;
    ++_generation;
    _retry?.cancel();
    _release();
    super.dispose();
  }
}
