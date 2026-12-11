import 'dart:async';

import 'package:admd/routing/app_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class MockUser extends Mock implements User {}

void main() {
  late StreamController<User?> stream;
  late GoRouterRefreshStream refresh;
  late GoRouter router;
  late int liveBuilds;

  setUp(() {
    stream = StreamController<User?>();
    refresh = GoRouterRefreshStream(stream.stream);
    liveBuilds = 0;
  });

  Future<void> mount(WidgetTester tester, String initialLocation) async {
    router = createAppRouter(
      authChanges: refresh,
      initialLocation: initialLocation,
      loginBuilder: (_) => const Scaffold(body: Text('Login destination')),
      homeBuilder: (_) => const Scaffold(body: Text('Home destination')),
      liveBuilder: (_) {
        liveBuilds++;
        return const Scaffold(body: Text('Live destination'));
      },
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
  }

  tearDown(() {
    router.dispose();
    refresh.dispose();
    unawaited(stream.close());
  });

  testWidgets(
    'Cold signed-out deep link never builds Live, then login opens Home',
    (tester) async {
      await mount(tester, 'admd://app/live');
      expect(liveBuilds, 0);
      stream.add(null);
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/login');
      expect(find.text('Login destination'), findsOneWidget);
      expect(liveBuilds, 0);
      stream.add(MockUser());
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/');
      expect(find.text('Home destination'), findsOneWidget);
    },
  );

  testWidgets(
    'Restored session honors a cold deep link after first auth event',
    (tester) async {
      await mount(tester, 'admd://app/live');
      expect(liveBuilds, 0);
      stream.add(MockUser());
      await tester.pumpAndSettle();
      expect(find.text('Live destination'), findsOneWidget);
      expect(router.routeInformationProvider.value.uri.path, '/live');
    },
  );

  testWidgets(
    'Auth refresh signs out from Home without navigation and avoids login loops',
    (tester) async {
      await mount(tester, '/');
      stream.add(MockUser());
      await tester.pumpAndSettle();
      expect(find.text('Home destination'), findsOneWidget);
      router.go('/login');
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/');
      stream.add(null);
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, '/login');
      stream.add(null);
      await tester.pumpAndSettle();
      expect(find.text('Login destination'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Signing out on pushed Live removes the private back stack', (
    tester,
  ) async {
    await mount(tester, '/');
    stream.add(MockUser());
    await tester.pumpAndSettle();
    unawaited(router.push<void>('/live'));
    await tester.pumpAndSettle();
    expect(find.text('Live destination'), findsOneWidget);
    stream.add(null);
    await tester.pumpAndSettle();
    expect(find.text('Login destination'), findsOneWidget);
    expect(find.text('Live destination'), findsNothing);
    expect(router.canPop(), isFalse);
    router.go('admd://app/live');
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/login');
  });

  testWidgets('An auth stream error fails closed', (tester) async {
    await mount(tester, '/live');
    stream.add(MockUser());
    await tester.pumpAndSettle();
    stream.addError(StateError('Session stream failed'));
    await tester.pumpAndSettle();
    expect(find.text('Login destination'), findsOneWidget);
    expect(find.text('Live destination'), findsNothing);
  });
}
