import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// Local stream-to-Listenable adapter (go_router does not export this helper).
/// Auth status comes from stream events, including the initial restored session.
class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<User?> stream) {
    _subscription = stream.listen(
      (user) {
        signedIn = user != null;
        _completeInitialState();
        notifyListeners();
      },
      onError: (Object error, StackTrace stack) {
        // Fail closed: never leave a private route visible on a stream failure.
        signedIn = false;
        _completeInitialState();
        notifyListeners();
      },
      onDone: () {
        signedIn = false;
        _completeInitialState();
        notifyListeners();
      },
    );
  }

  late final StreamSubscription<User?> _subscription;
  final _initialState = Completer<void>();
  bool signedIn = false;
  bool get isReady => _initialState.isCompleted;
  Future<void> get ready => _initialState.future;

  void _completeInitialState() {
    if (!isReady) _initialState.complete();
  }

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }
}

GoRouter createAppRouter({
  required GoRouterRefreshStream authChanges,
  required WidgetBuilder loginBuilder,
  required WidgetBuilder homeBuilder,
  required WidgetBuilder liveBuilder,
  String? initialLocation,
}) => GoRouter(
  initialLocation: initialLocation,
  refreshListenable: authChanges,
  redirect: (context, state) {
    // A cold-start deep link must wait for Firebase to restore its session.
    String? destination() {
      final atLogin = state.matchedLocation == '/login';
      if (!authChanges.signedIn && !atLogin) return '/login';
      if (authChanges.signedIn && atLogin) return '/';
      return null;
    }

    if (!authChanges.isReady) {
      return authChanges.ready.then((_) => destination());
    }
    return destination();
  },
  routes: [
    GoRoute(path: '/login', builder: (context, state) => loginBuilder(context)),
    GoRoute(path: '/', builder: (context, state) => homeBuilder(context)),
    GoRoute(path: '/live', builder: (context, state) => liveBuilder(context)),
  ],
);
