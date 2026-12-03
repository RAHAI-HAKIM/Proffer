import 'package:flutter_bloc/flutter_bloc.dart';

/// The one-time code this version accepts. A real code needs an SMS gateway,
/// which arrives with the backend in the final release.
const demoCode = '123456';

/// Who is signed in: the phone number of the account, or null when nobody is.
class AuthState {
  const AuthState({this.phone});

  final String? phone;

  bool get signedIn => phone != null;
}

String _compact(String? value) =>
    (value ?? '').trim().replaceAll(RegExp(r'[\s().-]'), '');

/// Digits only, with an optional leading "+", 8 to 15 of them.
String? validatePhone(String? value) {
  final phone = _compact(value);
  if (phone.isEmpty) return 'Enter your phone number';
  return RegExp(r'^\+?\d{8,15}$').hasMatch(phone)
      ? null
      : 'Enter a valid phone number';
}

String? validateCode(String? value) {
  final code = _compact(value);
  if (code.isEmpty) return 'Enter the 6-digit code';
  return RegExp(r'^\d{6}$').hasMatch(code) ? null : 'The code has 6 digits';
}

/// Holds the signed-in account. The releases swap how the code is checked and
/// keep this surface.
class AuthCubit extends Cubit<AuthState> {
  /// [signedInAs] starts the app already signed in (used by tests).
  AuthCubit({String? signedInAs}) : super(AuthState(phone: signedInAs));

  /// Signs in when [code] is the right one. Returns whether it was.
  bool signIn({required String phone, required String code}) {
    if (_compact(code) != demoCode) return false;
    emit(AuthState(phone: phone.trim()));
    return true;
  }

  void signOut() => emit(const AuthState());
}
