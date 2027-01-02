import 'package:flutter/material.dart';

import '../screens/reset_password_screen.dart';

/// Opens the reset screen for `sureapp://password-reset?token=…` links. The
/// token is a credential: keep it out of logs, telemetry and route names.
class PasswordResetLinkHandler {
  String? _openToken;

  static bool matches(Uri uri) =>
      uri.scheme == 'sureapp' && uri.host == 'password-reset';

  void open(NavigatorState navigator, Uri uri) {
    final token = uri.queryParameters['token'] ?? '';
    // A link that starts the app can arrive twice, as the initial link and on
    // the link stream.
    if (token.isEmpty || token == _openToken) return;

    _openToken = token;
    navigator
        .push(
      MaterialPageRoute<void>(builder: (_) => ResetPasswordScreen(token: token)),
    )
        .whenComplete(() {
      // The link stays valid until it is used, so let it open again.
      if (_openToken == token) _openToken = null;
    });
  }
}
