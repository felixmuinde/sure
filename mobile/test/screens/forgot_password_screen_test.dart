import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_mobile/models/password_reset_failure.dart';
import 'package:sure_mobile/screens/forgot_password_screen.dart';
import 'package:sure_mobile/services/auth_service.dart';

import '../support/localized_app.dart';

class _FakeAuthService extends AuthService {
  final emails = <String>[];
  // Lazy, so it is created inside the test's fake-async zone.
  late Completer<PasswordResetFailure?> response = Completer();

  @override
  Future<PasswordResetFailure?> requestPasswordReset({required String email}) {
    emails.add(email);
    return response.future;
  }
}

void main() {
  late _FakeAuthService authService;

  setUp(() => authService = _FakeAuthService());

  Future<void> pumpScreen(WidgetTester tester) => tester.pumpWidget(
        localizedApp(home: ForgotPasswordScreen(authService: authService)),
      );

  Future<void> submit(WidgetTester tester, String email) async {
    await tester.enterText(find.byType(TextFormField), email);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
  }

  testWidgets('validates the email before sending it', (tester) async {
    await pumpScreen(tester);

    await submit(tester, ' ');
    expect(find.text('Email is required'), findsOneWidget);

    await submit(tester, 'invalid');
    expect(find.text('Please enter a valid email'), findsOneWidget);
    expect(authService.emails, isEmpty);
  });

  testWidgets('sends one request and confirms without revealing the account',
      (tester) async {
    await pumpScreen(tester);

    await submit(tester, ' user@example.test ');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(authService.emails, ['user@example.test']);

    authService.response.complete(null);
    await tester.pumpAndSettle();
    expect(find.text('Check your inbox'), findsOneWidget);
    expect(find.textContaining('If an account exists'), findsOneWidget);
  });

  testWidgets('shows each failure and keeps the email for another try',
      (tester) async {
    const messages = {
      PasswordResetFailure.disabled: "isn't available on this server",
      PasswordResetFailure.unsupported: 'Use the web app instead',
      PasswordResetFailure.rateLimited: 'Too many attempts',
      PasswordResetFailure.network: "Couldn't reach your server",
      PasswordResetFailure.generic: 'Something went wrong',
    };
    await pumpScreen(tester);

    for (final MapEntry(key: failure, value: message) in messages.entries) {
      authService.response = Completer()..complete(failure);
      await submit(tester, 'user@example.test');
      await tester.pumpAndSettle();

      expect(find.textContaining(message), findsOneWidget, reason: '$failure');
      expect(find.text('user@example.test'), findsOneWidget);
    }
  });
}
