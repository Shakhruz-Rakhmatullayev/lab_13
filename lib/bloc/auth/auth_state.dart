part of 'auth_cubit.dart';

/// Every state is immutable (`final` fields, `const` constructors) and extends
/// [Equatable], so two states with the same data are `==`. BLoC skips an
/// `emit` that equals the current state, which avoids useless rebuilds.
sealed class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

/// Nothing has happened yet: the login form is shown.
final class AuthInitial extends AuthState {
  const AuthInitial();
}

/// Credentials are being checked: the button becomes a spinner.
final class AuthLoading extends AuthState {
  const AuthLoading();
}

/// Login worked: the listener navigates to the Catalog.
final class AuthSuccess extends AuthState {
  const AuthSuccess({required this.username, required this.email});

  final String username;
  final String email;

  @override
  List<Object?> get props => [username, email];
}

/// Login failed: the listener shows a red SnackBar with [message].
final class AuthError extends AuthState {
  const AuthError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
