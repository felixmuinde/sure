import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/password_reset_failure.dart';
import '../theme/sure_spacing.dart';

/// Error box shared by the two password reset screens.
class PasswordResetError extends StatelessWidget {
  const PasswordResetError({super.key, required this.failure});

  final PasswordResetFailure failure;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(SureSpacing.lg),
        decoration: BoxDecoration(
          color: colorScheme.errorContainer,
          borderRadius: BorderRadius.circular(SureSpacing.lg),
        ),
        child: Row(
          children: [
            Icon(Icons.error_outline, color: colorScheme.error),
            const SizedBox(width: SureSpacing.lg),
            Expanded(
              child: Text(
                _message(AppLocalizations.of(context)),
                style: TextStyle(color: colorScheme.onErrorContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _message(AppLocalizations l) => switch (failure) {
        PasswordResetFailure.disabled => l.passwordResetDisabledError,
        PasswordResetFailure.unsupported => l.passwordResetUnsupportedError,
        PasswordResetFailure.passwordRejected => l.passwordResetRejectedError,
        PasswordResetFailure.invalidLink => l.passwordResetInvalidLinkError,
        PasswordResetFailure.rateLimited => l.passwordResetRateLimitedError,
        PasswordResetFailure.network => l.passwordResetNetworkError,
        PasswordResetFailure.generic => l.passwordResetGenericError,
      };
}
