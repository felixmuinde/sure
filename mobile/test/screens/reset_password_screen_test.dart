import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sure_mobile/models/password_reset_failure.dart';
import 'package:sure_mobile/providers/auth_provider.dart';
import 'package:sure_mobile/screens/reset_password_screen.dart';
import 'package:sure_mobile/services/auth_service.dart';

import '../support/localized_app.dart';

class _FakeAuthService extends AuthService {
  final requests = <(String, String, String)>[];
  // Lazy, so it is created inside the test's fake-async zone.
  late Completer<PasswordResetFailure?> response = Completer();

  @override
  Future<PasswordResetFailure?> resetPassword({
    required String token,
    required String password,
    required String passwordConfirmation,
  }) {
    requests.add((token, password, passwordConfirmation));
    return response.future;
  }
}

class _FakeAuthProvider extends AuthProvider {
  int logouts = 0;
  Object? logoutError;

  @override
  Future<void> logout() async {
    logouts += 1;
    if (logoutError != null) throw logoutError!;
  }
}

void main() {
  const password = 'NewSecure1!';
  late _FakeAuthService authService;
  late _FakeAuthProvider authProvider;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    authService = _FakeAuthService();
    authProvider = _FakeAuthProvider();
  });

  Future<void> openScreen(WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: authProvider,
        child: localizedApp(home: const Scaffold(body: Text('First route'))),
      ),
    );
    tester.state<NavigatorState>(find.byType(Navigator)).push(
          MaterialPageRoute<void>(
            builder: (_) => ResetPasswordScreen(
              token: 'reset-token',
              authService: authService,
            ),
          ),
        );
    await tester.pumpAndSettle();
  }

  Future<void> submit(
    WidgetTester tester,
    String password, [
    String? confirmation,
  ]) async {
    await tester.enterText(find.byType(TextFormField).first, password);
    await tester.enterText(
        find.byType(TextFormField).last, confirmation ?? password);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
  }

  testWidgets('checks the password before sending it', (tester) async {
    await openScreen(tester);

    await submit(tester, '');
    expect(find.text('Password is required'), findsOneWidget);

    await submit(tester, 'password');
    expect(find.text("Password doesn't meet all the requirements"),
        findsOneWidget);

    await submit(tester, 'Aa1!${'a' * 69}');
    expect(find.text('Password is too long'), findsOneWidget);

    await submit(tester, password, 'Different1!');
    expect(find.text("Passwords don't match"), findsOneWidget);

    expect(authService.requests, isEmpty);
  });

  testWidgets('ticks off the requirements while typing', (tester) async {
    await openScreen(tester);
    final met = find.byIcon(Icons.check_circle);

    for (final (text, count) in [('', 0), ('a1', 1), ('aA1', 2), ('aA1!', 3)]) {
      await tester.enterText(find.byType(TextFormField).first, text);
      await tester.pump();
      expect(met, findsNWidgets(count), reason: text);
    }

    await tester.enterText(find.byType(TextFormField).first, password);
    await tester.pump();
    expect(met, findsNWidgets(4));
  });

  testWidgets('signs out and returns to the first route on success',
      (tester) async {
    await openScreen(tester);
    await submit(tester, password);
    expect(authService.requests, [('reset-token', password, password)]);

    authService.response.complete(null);
    await tester.pumpAndSettle();

    expect(authProvider.logouts, 1);
    expect(find.text('First route'), findsOneWidget);
    expect(find.text('Password updated. Please sign in.'), findsOneWidget);
  });

  testWidgets('still succeeds when clearing stored credentials fails',
      (tester) async {
    authProvider.logoutError = Exception('keystore error');
    authService.response.complete(null);
    await openScreen(tester);

    await submit(tester, password);
    await tester.pumpAndSettle();

    expect(find.text('Password updated. Please sign in.'), findsOneWidget);
  });

  testWidgets('signs out even if the user leaves during the request',
      (tester) async {
    await openScreen(tester);
    await submit(tester, password);

    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
    authService.response.complete(null);
    await tester.pumpAndSettle();

    expect(authProvider.logouts, 1);
  });

  testWidgets('shows each failure and keeps the password for another try',
      (tester) async {
    const messages = {
      PasswordResetFailure.passwordRejected: "didn't accept this password",
      PasswordResetFailure.invalidLink: 'invalid or has expired',
      PasswordResetFailure.network: "Couldn't reach your server",
    };
    await openScreen(tester);

    for (final MapEntry(key: failure, value: message) in messages.entries) {
      authService.response = Completer()..complete(failure);
      await submit(tester, password);
      await tester.pumpAndSettle();

      expect(find.textContaining(message), findsOneWidget, reason: '$failure');
      expect(find.text(password), findsNWidgets(2));
    }
    expect(authProvider.logouts, 0);
  });
}
