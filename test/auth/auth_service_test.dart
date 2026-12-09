import 'package:flutter_test/flutter_test.dart';
import 'package:proffer/features/auth/auth_service.dart';

void main() {
  test(
    'fake authentication accepts password1 and reports invalid passwords',
    () async {
      final service = FakeAuthService();

      await service.signIn(email: 'demo@example.com', password: 'password1');
      await expectLater(
        service.signIn(email: 'demo@example.com', password: 'wrong'),
        throwsA(
          isA<AuthFailure>().having(
            (failure) => failure.code,
            'code',
            AuthError.wrongCredentials,
          ),
        ),
      );
      await service.signOut();
    },
  );
}
