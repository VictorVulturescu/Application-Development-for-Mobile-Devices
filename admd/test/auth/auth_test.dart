import 'dart:async';

import 'package:admd/auth/auth_gate.dart';
import 'package:admd/auth/auth_service.dart';
import 'package:admd/auth/login_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:mocktail/mocktail.dart';

class MockAuth extends Mock implements FirebaseAuth {}

class MockGoogle extends Mock implements GoogleSignIn {}

class MockUser extends Mock implements User {}

class MockCredential extends Mock implements UserCredential {}

class MockService extends Mock implements AuthService {}

void main() {
  test(
    'Email is trimmed, password is preserved, and Firebase owns sign-in',
    () async {
      final firebase = MockAuth();
      final service = AuthService(auth: firebase, google: MockGoogle());
      when(
        () => firebase.createUserWithEmailAndPassword(
          email: 'a@b.com',
          password: ' secret ',
        ),
      ).thenAnswer((_) async => MockCredential());
      when(
        () => firebase.signInWithEmailAndPassword(
          email: 'a@b.com',
          password: ' secret ',
        ),
      ).thenAnswer((_) async => MockCredential());
      await service.signUp(' a@b.com ', ' secret ');
      await service.signIn(' a@b.com ', ' secret ');
      verify(
        () => firebase.createUserWithEmailAndPassword(
          email: 'a@b.com',
          password: ' secret ',
        ),
      ).called(1);
      verify(
        () => firebase.signInWithEmailAndPassword(
          email: 'a@b.com',
          password: ' secret ',
        ),
      ).called(1);
    },
  );

  test(
    'Sign-out clears Google and Firebase, including Google failure',
    () async {
      final firebase = MockAuth();
      final google = MockGoogle();
      final service = AuthService(auth: firebase, google: google);
      when(() => firebase.signOut()).thenAnswer((_) async {});
      when(() => google.signOut()).thenAnswer((_) async {});
      await service.signOut();
      verifyInOrder([() => google.signOut(), () => firebase.signOut()]);

      when(() => google.signOut()).thenThrow(StateError('Google unavailable'));
      await expectLater(service.signOut(), throwsStateError);
      verify(() => firebase.signOut()).called(1);
    },
  );

  test('Failed credentials never disclose whether an account exists', () {
    final messages = [
      'user-not-found',
      'wrong-password',
      'invalid-credential',
      'user-disabled',
    ].map(mapAuthError).toSet();
    expect(messages, {'Sign-in failed. Check your email and password.'});
  });

  testWidgets('Auth stream gates Home and reacts to external sign-out', (
    tester,
  ) async {
    final service = MockService();
    final changes = StreamController<User?>();
    when(() => service.authStateChanges()).thenAnswer((_) => changes.stream);
    await tester.pumpWidget(
      MaterialApp(
        home: AuthGate(
          auth: service,
          homeBuilder: (_) => const Text('Private Home'),
        ),
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Private Home'), findsNothing);
    changes.add(null);
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    changes.add(MockUser());
    await tester.pumpAndSettle();
    expect(find.text('Private Home'), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);
    changes.add(null);
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('Private Home'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    unawaited(changes.close());
  });

  testWidgets(
    'Login validates input, prevents duplicate requests, and shows safe errors',
    (tester) async {
      final service = MockService();
      final request = Completer<void>();
      when(() => service.signIn('a@b.com', 'secret'))
          .thenAnswer((_) => request.future);
      await tester.pumpWidget(MaterialApp(home: LoginScreen(auth: service)));
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pump();
      expect(find.text('Enter a valid email address.'), findsOneWidget);
      verifyNever(() => service.signIn(any(), any()));
      await tester.enterText(find.byType(TextFormField).first, 'a@b.com');
      await tester.enterText(find.byType(TextFormField).last, 'secret');
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pump();
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
      request.completeError(FirebaseAuthException(code: 'user-not-found'));
      await tester.pumpAndSettle();
      expect(
        find.text('Sign-in failed. Check your email and password.'),
        findsOneWidget,
      );
      verify(() => service.signIn('a@b.com', 'secret')).called(1);
    },
  );

  testWidgets('Google cancellation leaves login usable without an error', (
    tester,
  ) async {
    final service = MockService();
    when(() => service.signInWithGoogle()).thenThrow(
      const GoogleSignInException(code: GoogleSignInExceptionCode.canceled),
    );
    await tester.pumpWidget(MaterialApp(home: LoginScreen(auth: service)));
    await tester.tap(find.text('Continue with Google'));
    await tester.pumpAndSettle();
    expect(find.text('Google sign-in failed. Please try again.'), findsNothing);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNotNull,
    );
  });
}
