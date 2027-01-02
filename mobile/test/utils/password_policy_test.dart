import 'package:flutter_test/flutter_test.dart';
import 'package:sure_mobile/utils/password_policy.dart';

void main() {
  test('reports each unmet requirement', () {
    const cases = {
      'NewSecure1!': <PasswordRequirement>{},
      'Ab1!': {PasswordRequirement.length},
      'newsecure1!': {PasswordRequirement.mixedCase},
      'NEWSECURE1!': {PasswordRequirement.mixedCase},
      'NewSecure!!': {PasswordRequirement.number},
      'NewSecure11': {PasswordRequirement.specialCharacter},
      // The server doesn't count these as special characters.
      'NewSecure1-_': {PasswordRequirement.specialCharacter},
      '': {
        PasswordRequirement.length,
        PasswordRequirement.mixedCase,
        PasswordRequirement.number,
        PasswordRequirement.specialCharacter,
      },
    };

    cases.forEach((password, unmet) {
      expect(PasswordPolicy.unmetRequirements(password), unmet,
          reason: password);
    });
  });

  test('counts characters, not UTF-16 units, toward the minimum', () {
    expect(PasswordPolicy.unmetRequirements('Aa1!😀😀😀'),
        {PasswordRequirement.length});
    expect(PasswordPolicy.unmetRequirements('Aa1!😀😀😀😀'), isEmpty);
  });

  test('counts bytes toward the maximum', () {
    expect(PasswordPolicy.unmetRequirements('Aa1!${'a' * 68}'), isEmpty);
    expect(PasswordPolicy.unmetRequirements('Aa1!${'a' * 69}'),
        {PasswordRequirement.maxBytes});
    expect(PasswordPolicy.unmetRequirements('Aa1!${'é' * 35}'),
        {PasswordRequirement.maxBytes});
  });
}
