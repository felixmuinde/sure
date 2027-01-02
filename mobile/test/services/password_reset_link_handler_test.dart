import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_mobile/screens/reset_password_screen.dart';
import 'package:sure_mobile/services/password_reset_link_handler.dart';

import '../support/localized_app.dart';

class _RouteNames extends NavigatorObserver {
  final names = <String?>[];

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      names.add(route.settings.name);
}

void main() {
  final link = Uri.parse('sureapp://password-reset?token=a%2Bb%2Fc%3D%26d');

  test('matches only password reset links', () {
    expect(PasswordResetLinkHandler.matches(link), isTrue);
    for (final other in [
      'sureapp://oauth/callback?code=1',
      'sureapp://other?token=1',
      'https://password-reset?token=1',
    ]) {
      expect(PasswordResetLinkHandler.matches(Uri.parse(other)), isFalse);
    }
  });

  testWidgets('opens the reset screen once, and again after it is closed',
      (tester) async {
    final routes = _RouteNames();
    await tester.pumpWidget(
      localizedApp(home: const Text('Home'), navigatorObservers: [routes]),
    );
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    final handler = PasswordResetLinkHandler();

    handler.open(navigator, link);
    handler.open(navigator, link);
    await tester.pumpAndSettle();
    final screen = tester
        .widget<ResetPasswordScreen>(find.byType(ResetPasswordScreen));
    expect(screen.token, 'a+b/c=&d');

    navigator.pop();
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);

    handler.open(navigator, link);
    await tester.pumpAndSettle();
    expect(find.byType(ResetPasswordScreen), findsOneWidget);
    expect(routes.names, ['/', null, null]);
  });

  testWidgets('ignores a link without a token', (tester) async {
    await tester.pumpWidget(localizedApp(home: const Text('Home')));
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));

    for (final link in ['sureapp://password-reset', 'sureapp://password-reset?token=']) {
      PasswordResetLinkHandler().open(navigator, Uri.parse(link));
    }
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);
  });
}
