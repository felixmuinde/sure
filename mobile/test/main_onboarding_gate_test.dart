import 'package:flutter_test/flutter_test.dart';
import 'package:sure_mobile/main.dart';

void main() {
  group('isOnboardingComplete', () {
    test(
        'authenticated with current server consent is complete even when the '
        'local flag was wiped (reinstall regression)', () {
      expect(
        isOnboardingComplete(
          localFlag: false,
          isAuthenticated: true,
          countryConfirmationRequired: false,
        ),
        isTrue,
      );
    });

    test('authenticated but consent still required is not complete', () {
      expect(
        isOnboardingComplete(
          localFlag: false,
          isAuthenticated: true,
          countryConfirmationRequired: true,
        ),
        isFalse,
      );
    });

    test('unauthenticated without the local flag is not complete', () {
      expect(
        isOnboardingComplete(
          localFlag: false,
          isAuthenticated: false,
          countryConfirmationRequired: false,
        ),
        isFalse,
      );
    });

    test('local flag short-circuits regardless of auth/consent state', () {
      expect(
        isOnboardingComplete(
          localFlag: true,
          isAuthenticated: false,
          countryConfirmationRequired: true,
        ),
        isTrue,
      );
    });
  });
}
