import 'package:equatable/equatable.dart';

import 'package:mobile_app/shared/models/user_model.dart';

/// Status of the login operation.
enum LoginStatus {
  /// Idle — awaiting user input.
  initial,

  /// Login request is in flight.
  loading,

  /// Login succeeded — [LoginState.user] contains the authenticated user.
  success,

  /// Login failed — [LoginState.errorMessage] has the detail key.
  failure,

  /// The user's account is banned — navigate to the banned screen.
  banned,
}

/// Immutable state for [LoginCubit].
class LoginState extends Equatable {
  final LoginStatus status;
  final UserModel? user;
  final String? errorMessage;

  const LoginState({
    this.status = LoginStatus.initial,
    this.user,
    this.errorMessage,
  });

  LoginState copyWith({
    LoginStatus? status,
    UserModel? user,
    String? errorMessage,
  }) {
    return LoginState(
      status: status ?? this.status,
      user: user ?? this.user,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, user, errorMessage];
}
