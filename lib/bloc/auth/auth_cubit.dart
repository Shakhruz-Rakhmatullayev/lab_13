import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'auth_state.dart';

/// Demo account accepted by [AuthCubit.login].
const kDemoEmail = 'student@narxoz.kz';
const kDemoPassword = '123456';

/// Authentication state machine:
///
/// ```
/// AuthInitial ──login()──▶ AuthLoading ──▶ AuthSuccess(username, email)
///                                     └──▶ AuthError(message)
/// ```
class AuthCubit extends Cubit<AuthState> {
  AuthCubit({this.delay = const Duration(seconds: 2)})
    : super(const AuthInitial());

  /// Simulated network latency.
  final Duration delay;

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  /// Always emits [AuthLoading] first, then [AuthSuccess] or [AuthError]
  /// after [delay]. Because Loading sits between two errors, the same error
  /// twice in a row is still a new state, so the SnackBar shows again
  /// (Equatable would otherwise skip an emit equal to the current state).
  Future<void> login(String email, String password) async {
    if (state is AuthLoading) return; // ignore double taps

    emit(const AuthLoading());
    await Future<void>.delayed(delay);
    if (isClosed) return;

    final cleanEmail = email.trim().toLowerCase();
    final error = _validate(cleanEmail, password);
    if (error != null) {
      emit(AuthError(error));
      return;
    }
    emit(AuthSuccess(username: cleanEmail.split('@').first, email: cleanEmail));
  }

  /// Returns an error message, or null when the credentials are valid.
  String? _validate(String email, String password) {
    if (email.isEmpty || password.isEmpty) {
      return 'Please enter your email and password.';
    }
    if (!_emailPattern.hasMatch(email)) {
      return 'Please enter a valid email address.';
    }
    if (password.length < 6) {
      return 'Password must be at least 6 characters.';
    }
    if (email != kDemoEmail || password != kDemoPassword) {
      return 'Invalid email or password.';
    }
    return null;
  }

  void logout() => emit(const AuthInitial());
}
