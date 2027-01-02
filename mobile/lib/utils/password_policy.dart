import 'dart:convert';

enum PasswordRequirement {
  length,
  maxBytes,
  mixedCase,
  number,
  specialCharacter,
}

/// The server's password rules, checked in the app for immediate feedback.
/// Keep in sync with `app/models/password_policy.rb`.
class PasswordPolicy {
  const PasswordPolicy._();

  static const int minLength = 8;
  static const int maxBytes = 72;

  static final RegExp _uppercase = RegExp('[A-Z]');
  static final RegExp _lowercase = RegExp('[a-z]');
  static final RegExp _digit = RegExp('[0-9]');
  static final RegExp _specialCharacter = RegExp(r'[!@#$%^&*(),.?":{}|<>]');

  static Set<PasswordRequirement> unmetRequirements(String password) {
    return {
      // Runes match Ruby's String#length; String.length counts an emoji twice.
      if (password.runes.length < minLength) PasswordRequirement.length,
      if (utf8.encode(password).length > maxBytes) PasswordRequirement.maxBytes,
      if (!_uppercase.hasMatch(password) || !_lowercase.hasMatch(password))
        PasswordRequirement.mixedCase,
      if (!_digit.hasMatch(password)) PasswordRequirement.number,
      if (!_specialCharacter.hasMatch(password))
        PasswordRequirement.specialCharacter,
    };
  }
}
