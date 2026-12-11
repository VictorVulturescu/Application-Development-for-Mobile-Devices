import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import 'live_connection.dart';

class LiveScreen extends StatefulWidget {
  const LiveScreen({super.key});

  @override
  State<LiveScreen> createState() => _LiveScreenState();
}

class _LiveScreenState extends State<LiveScreen> with WidgetsBindingObserver {
  final _input = TextEditingController();
  late final LiveConnection _connection;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    const configured = String.fromEnvironment('LIVE_WS_URL');
    final host = defaultTargetPlatform == TargetPlatform.android
        ? '10.0.2.2'
        : 'localhost';
    _connection = LiveConnection(
      uri: Uri.parse(configured.isEmpty ? 'ws://$host:8080/echo' : configured),
    );
    unawaited(_connection.connect());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_connection.connect());
    }
  }

  void _send() {
    if (_connection.send(_input.text)) _input.clear();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _connection.dispose();
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Live'),
      leading: IconButton(
        tooltip: 'Back to Home',
        icon: const Icon(Icons.arrow_back),
        onPressed: () => context.go('/'),
      ),
    ),
    body: SafeArea(
      child: ListenableBuilder(
        listenable: _connection,
        builder: (context, _) {
          final live = _connection.status == LiveStatus.live;
          final messages = _connection.messages;
          final label = switch (_connection.status) {
            LiveStatus.connecting => 'Connecting…',
            LiveStatus.live => 'Live',
            LiveStatus.disconnected => 'Disconnected · retrying automatically',
          };
          return Column(
            children: [
              Material(
                color: live
                    ? Theme.of(context).colorScheme.primaryContainer
                    : Theme.of(context).colorScheme.surfaceContainerHighest,
                child: ListTile(
                  leading: Icon(live ? Icons.wifi : Icons.wifi_off),
                  title: Semantics(liveRegion: true, child: Text(label)),
                  trailing: _connection.status == LiveStatus.disconnected
                      ? TextButton(
                          onPressed: () => unawaited(_connection.connect()),
                          child: const Text('Retry now'),
                        )
                      : null,
                ),
              ),
              Expanded(
                child: messages.isEmpty
                    ? const Center(
                        child: Text('No messages yet. Send one below.'),
                      )
                    : ListView.builder(
                        reverse: true,
                        padding: const EdgeInsets.all(16),
                        itemCount: messages.length,
                        itemBuilder: (context, index) => Card(
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Text(messages[messages.length - 1 - index]),
                          ),
                        ),
                      ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _input,
                        decoration: const InputDecoration(
                          labelText: 'Message',
                          border: OutlineInputBorder(),
                        ),
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _send(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      tooltip: 'Send message',
                      onPressed: live ? _send : null,
                      icon: const Icon(Icons.send),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}
