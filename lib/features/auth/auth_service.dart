import 'dart:async';

enum AuthError {
  wrongCredentials,
  emailInUse,
  weakPassword,
  invalidEmail,
  tooManyRequests,
  network,
  unknown,
}

class AuthUser {
  const AuthUser({required this.uid, required this.email, this.name});

  final String uid;
  final String email;
  final String? name;
}

class AuthFailure implements Exception {
  const AuthFailure(this.code);

  final AuthError code;
}

abstract interface class AuthService {
  Stream<AuthUser?> get user;
  Future<void> signIn({required String email, required String password});
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  });
  Future<void> resetPassword(String email);
  Future<void> signOut();
}

class FakeAuthService implements AuthService {
  final _users = StreamController<AuthUser?>.broadcast();
  AuthUser? _currentUser;

  @override
  Stream<AuthUser?> get user async* {
    yield _currentUser;
    yield* _users.stream;
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    if (password != 'password1') {
      throw const AuthFailure(AuthError.wrongCredentials);
    }
    _currentUser = AuthUser(uid: email, email: email);
    _users.add(_currentUser);
  }

  @override
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    if (password != 'password1') {
      throw const AuthFailure(AuthError.weakPassword);
    }
    _currentUser = AuthUser(uid: email, email: email, name: name);
    _users.add(_currentUser);
  }

  @override
  Future<void> resetPassword(String email) async {}

  @override
  Future<void> signOut() async {
    _currentUser = null;
    _users.add(null);
  }
}
