import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:google_sign_in/google_sign_in.dart' as google_sign_in;

enum AuthError {
  wrongCredentials,
  emailInUse,
  weakPassword,
  invalidEmail,
  tooManyRequests,
  network,
  googleCancelled,
  googleFailed,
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
  Future<void> signInWithGoogle();
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  });
  Future<void> resetPassword(String email);
  Future<void> signOut();
}

abstract interface class GoogleSignInGateway {
  Future<String?> getIdToken();
}

class FirebaseGoogleSignInGateway implements GoogleSignInGateway {
  FirebaseGoogleSignInGateway({google_sign_in.GoogleSignIn? signIn})
    : _signIn = signIn ?? google_sign_in.GoogleSignIn.instance;

  final google_sign_in.GoogleSignIn _signIn;
  Future<void>? _initialization;

  @override
  Future<String?> getIdToken() async {
    _initialization ??= _signIn.initialize();
    await _initialization;
    final account = await _signIn.authenticate();
    return account.authentication.idToken;
  }
}

class FirebaseAuthService implements AuthService {
  FirebaseAuthService(this._auth, {GoogleSignInGateway? googleSignIn})
    : _googleSignIn = googleSignIn ?? FirebaseGoogleSignInGateway();

  final firebase_auth.FirebaseAuth _auth;
  final GoogleSignInGateway _googleSignIn;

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
  Future<void> signInWithGoogle() async {
    try {
      final idToken = await _googleSignIn.getIdToken();
      if (idToken == null) {
        throw const AuthFailure(AuthError.googleCancelled);
      }
      await _auth.signInWithCredential(
        firebase_auth.GoogleAuthProvider.credential(idToken: idToken),
      );
    } on AuthFailure {
      rethrow;
    } on firebase_auth.FirebaseAuthException catch (error) {
      throw AuthFailure(_mapFirebaseError(error.code));
    } on google_sign_in.GoogleSignInException catch (error) {
      switch (error.code) {
        case google_sign_in.GoogleSignInExceptionCode.canceled:
        case google_sign_in.GoogleSignInExceptionCode.interrupted:
          throw const AuthFailure(AuthError.googleCancelled);
        default:
          throw const AuthFailure(AuthError.googleFailed);
      }
    }
  }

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
  Future<void> signInWithGoogle() async {
    _currentUser = const AuthUser(
      uid: 'google-user',
      email: 'google@example.com',
      name: 'Google User',
    );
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
