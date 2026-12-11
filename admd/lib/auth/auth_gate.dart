import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'auth_service.dart';
import 'login_screen.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key, required this.auth, required this.homeBuilder});

  final AuthService auth;
  final WidgetBuilder homeBuilder;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late Stream<User?> _authChanges;

  @override
  void initState() {
    super.initState();
    _authChanges = widget.auth.authStateChanges();
  }

  @override
  void didUpdateWidget(AuthGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.auth != widget.auth) {
      _authChanges = widget.auth.authStateChanges();
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
    stream: _authChanges,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return const Scaffold(
          body: Center(
            child: Text('Unable to check your session. Restart the app.'),
          ),
        );
      }
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      return snapshot.data == null
          ? LoginScreen(auth: widget.auth)
          : widget.homeBuilder(context);
    },
  );
}
