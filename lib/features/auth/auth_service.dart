import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;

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

class FirebaseAuthService implements AuthService {
  FirebaseAuthService(this._auth);

  final firebase_auth.FirebaseAuth _auth;

  @override
  Stream<AuthUser?> get user => _auth.authStateChanges().map(
    (user) => user == null ? null : _toAuthUser(user),
  );

  @override
  Future<void> signIn({required String email, required String password}) =>
      _withMappedFirebaseErrors(
        () => _auth.signInWithEmailAndPassword(
          email: email.trim(),
          password: password,
        ),
      );

  @override
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) => _withMappedFirebaseErrors(() async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user;
    if (user == null) throw const AuthFailure(AuthError.unknown);
    await user.updateDisplayName(name.trim());
  });

  @override
  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on firebase_auth.FirebaseAuthException catch (error) {
      if (error.code == 'user-not-found') return;
      throw AuthFailure(_mapFirebaseError(error.code));
    }
  }

  @override
  Future<void> signOut() => _withMappedFirebaseErrors(_auth.signOut);

  Future<T> _withMappedFirebaseErrors<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on firebase_auth.FirebaseAuthException catch (error) {
      throw AuthFailure(_mapFirebaseError(error.code));
    }
  }

  static AuthUser _toAuthUser(firebase_auth.User user) =>
      AuthUser(uid: user.uid, email: user.email ?? '', name: user.displayName);

  static AuthError _mapFirebaseError(String code) => switch (code) {
    'invalid-email' => AuthError.invalidEmail,
    'user-not-found' ||
    'wrong-password' ||
    'invalid-credential' => AuthError.wrongCredentials,
    'email-already-in-use' => AuthError.emailInUse,
    'weak-password' => AuthError.weakPassword,
    'too-many-requests' => AuthError.tooManyRequests,
    'network-request-failed' => AuthError.network,
    _ => AuthError.unknown,
  };
}

class FakeAuthService implements AuthService {
  final _users = StreamController<AuthUser?>.broadcast();
  final _registeredEmails = <String>{};
  AuthUser? _currentUser;

  @override
  Stream<AuthUser?> get user {
    late final StreamController<AuthUser?> stream;
    StreamSubscription<AuthUser?>? subscription;
    stream = StreamController<AuthUser?>(
      sync: true,
      onListen: () {
        subscription = _users.stream.listen(
          stream.add,
          onError: stream.addError,
        );
        stream.add(_currentUser);
      },
      onCancel: () => subscription?.cancel(),
    );
    return stream.stream;
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    if (password != 'password1') {
      throw const AuthFailure(AuthError.wrongCredentials);
    }
    final normalizedEmail = email.trim().toLowerCase();
    _registeredEmails.add(normalizedEmail);
    _currentUser = AuthUser(uid: normalizedEmail, email: email.trim());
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
    final normalizedEmail = email.trim().toLowerCase();
    if (_registeredEmails.contains(normalizedEmail)) {
      throw const AuthFailure(AuthError.emailInUse);
    }
    _registeredEmails.add(normalizedEmail);
    _currentUser = AuthUser(
      uid: normalizedEmail,
      email: email.trim(),
      name: name.trim(),
    );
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
