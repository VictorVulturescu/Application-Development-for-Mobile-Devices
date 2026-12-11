import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Task II route destination. Task III will add the WebSocket connection.
class LiveScreen extends StatelessWidget {
  const LiveScreen({super.key});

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
    body: const Center(child: Text('No live messages yet.')),
  );
}
