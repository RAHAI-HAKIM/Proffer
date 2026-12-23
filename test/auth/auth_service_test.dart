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

  test('fake sign-up rejects weak passwords and duplicate emails', () async {
    final service = FakeAuthService();

    await expectLater(
      service.signUp(name: 'Ada', email: 'ada@example.com', password: 'weak'),
      throwsA(
        isA<AuthFailure>().having(
          (failure) => failure.code,
          'code',
          AuthError.weakPassword,
        ),
      ),
    );
    await service.signUp(
      name: 'Ada',
      email: 'ada@example.com',
      password: 'password1',
    );
    await expectLater(
      service.signUp(
        name: 'Ada again',
        email: 'ADA@example.com',
        password: 'password1',
      ),
      throwsA(
        isA<AuthFailure>().having(
          (failure) => failure.code,
          'code',
          AuthError.emailInUse,
        ),
      ),
    );
    await service.signOut();
  });

  test('fake Google sign-in creates a user', () async {
    final service = FakeAuthService();
    await service.signInWithGoogle();
    await expectLater(
      service.user.first,
      completion(
        isA<AuthUser>()
            .having((user) => user.uid, 'uid', 'google-user')
            .having((user) => user.email, 'email', 'google@example.com'),
      ),
    );
  });
}
