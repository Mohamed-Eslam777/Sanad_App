import 'package:equatable/equatable.dart';

/// Status of the registration operation.
enum RegisterStatus {
  /// Idle — awaiting user input.
  initial,

  /// Registration request is in flight.
  loading,

  /// Registration succeeded — navigate back to login.
  success,

  /// Registration failed — [RegisterState.errorMessage] has the detail key.
  failure,
}

/// Immutable state for [RegisterCubit].
class RegisterState extends Equatable {
  final RegisterStatus status;
  final String? errorMessage;

  const RegisterState({
    this.status = RegisterStatus.initial,
    this.errorMessage,
  });

  RegisterState copyWith({
    RegisterStatus? status,
    String? errorMessage,
  }) {
    return RegisterState(
      status: status ?? this.status,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, errorMessage];
}
