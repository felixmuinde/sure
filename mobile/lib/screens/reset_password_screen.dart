import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../models/password_reset_failure.dart';
import '../providers/auth_provider.dart';
import '../services/auth_service.dart';
import '../services/log_service.dart';
import '../theme/sure_colors.dart';
import '../theme/sure_spacing.dart';
import '../utils/password_policy.dart';
import '../widgets/password_reset_error.dart';
import '../widgets/sure_button.dart';
import '../widgets/sure_text_field.dart';

/// Sets a new password with the token from an emailed reset link.
class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key, required this.token, this.authService});

  final String token;

  /// Test seam; production uses the default service.
  final AuthService? authService;

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmationController = TextEditingController();
  late final AuthService _authService = widget.authService ?? AuthService();
  bool _obscureText = true;
  bool _isLoading = false;
  PasswordResetFailure? _failure;

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmationController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isLoading || !_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _failure = null;
    });

    // Read before awaiting: the sign-out below must still happen if the user
    // leaves this screen while the request is running.
    final authProvider = context.read<AuthProvider>();
    final failure = await _authService.resetPassword(
      token: widget.token,
      password: _passwordController.text,
      passwordConfirmation: _confirmationController.text,
    );

    if (failure == null) await _signOutLocally(authProvider);
    if (!mounted) return;

    if (failure != null) {
      setState(() {
        _isLoading = false;
        _failure = failure;
      });
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context).resetPasswordSuccess),
      ),
    );
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  /// The server has already ended every session, so a stored one is useless
  /// even when deleting it fails, and the reset itself still succeeded.
  Future<void> _signOutLocally(AuthProvider authProvider) async {
    try {
      await authProvider.logout();
    } catch (e) {
      LogService.instance.error(
        'ResetPasswordScreen',
        'Sign-out after password reset failed with ${e.runtimeType}',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.resetPasswordTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(SureSpacing.xxxl),
          child: AutofillGroup(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_failure != null) ...[
                    PasswordResetError(failure: _failure!),
                    const SizedBox(height: SureSpacing.xl),
                  ],
                  SureTextField(
                    controller: _passwordController,
                    label: l.resetPasswordNewLabel,
                    obscureText: _obscureText,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.newPassword],
                    prefixIcon: const Icon(Icons.lock_outlined),
                    suffixIcon: _visibilityToggle(l),
                    validator: (value) => _validatePassword(l, value ?? ''),
                  ),
                  const SizedBox(height: SureSpacing.lg),
                  ValueListenableBuilder(
                    valueListenable: _passwordController,
                    builder: (context, value, _) =>
                        _PasswordChecklist(password: value.text),
                  ),
                  const SizedBox(height: SureSpacing.xl),
                  SureTextField(
                    controller: _confirmationController,
                    label: l.resetPasswordConfirmLabel,
                    obscureText: _obscureText,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.newPassword],
                    prefixIcon: const Icon(Icons.lock_outlined),
                    validator: (value) => value == _passwordController.text
                        ? null
                        : l.resetPasswordMismatch,
                    onFieldSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: SureSpacing.xxxl),
                  SureButton(
                    label: l.resetPasswordSubmit,
                    size: SureButtonSize.lg,
                    fullWidth: true,
                    loading: _isLoading,
                    onPressed: _submit,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _visibilityToggle(AppLocalizations l) {
    return IconButton(
      icon: Icon(
        _obscureText
            ? Icons.visibility_outlined
            : Icons.visibility_off_outlined,
      ),
      tooltip: _obscureText ? l.resetPasswordShow : l.resetPasswordHide,
      onPressed: () => setState(() => _obscureText = !_obscureText),
    );
  }

  String? _validatePassword(AppLocalizations l, String password) {
    if (password.isEmpty) return l.loginPasswordRequired;

    final unmet = PasswordPolicy.unmetRequirements(password);
    if (unmet.contains(PasswordRequirement.maxBytes)) {
      return l.resetPasswordTooLong;
    }
    return unmet.isEmpty ? null : l.resetPasswordRequirementsUnmet;
  }
}

/// Password rules with a live check mark each, like the web sign-up form. The
/// maximum length has no row; going over it shows a validation error instead.
class _PasswordChecklist extends StatelessWidget {
  const _PasswordChecklist({required this.password});

  final String password;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final palette = SureColors.of(context).palette;
    final unmet = PasswordPolicy.unmetRequirements(password);
    final rows = {
      PasswordRequirement.length: l.resetPasswordRuleLength,
      PasswordRequirement.mixedCase: l.resetPasswordRuleCase,
      PasswordRequirement.number: l.resetPasswordRuleNumber,
      PasswordRequirement.specialCharacter: l.resetPasswordRuleSpecial,
    };

    return Column(
      children: [
        for (final MapEntry(key: requirement, value: label) in rows.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: SureSpacing.xs),
            child: MergeSemantics(
              child: Semantics(
                checked: !unmet.contains(requirement),
                child: Row(
                  children: [
                    Icon(
                      unmet.contains(requirement)
                          ? Icons.circle_outlined
                          : Icons.check_circle,
                      size: 16,
                      color: unmet.contains(requirement)
                          ? palette.textSubdued
                          : palette.success,
                    ),
                    const SizedBox(width: SureSpacing.md),
                    Expanded(
                      child: Text(
                        label,
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: palette.textSecondary),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
