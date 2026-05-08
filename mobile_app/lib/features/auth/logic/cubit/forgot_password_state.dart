import 'package:equatable/equatable.dart';

/// The current step/status of the forgot-password flow.
enum ForgotPasswordStatus {
  /// Idle — awaiting user input.
  initial,

  /// A network request is in flight.
  loading,

  /// OTP was sent successfully — navigate to OTP screen.
  otpSent,

  /// OTP was verified successfully — navigate to reset screen.
  otpVerified,

  /// Password was reset successfully — navigate to login.
  passwordReset,

  /// An error occurred — [ForgotPasswordState.errorMessage] has the detail.
  failure,
}

/// Immutable state for [ForgotPasswordCubit].
class ForgotPasswordState extends Equatable {
  final ForgotPasswordStatus status;
  final String? errorMessage;

  /// Server-returned success message (e.g. "OTP sent to phone").
  final String? successMessage;

  const ForgotPasswordState({
    this.status = ForgotPasswordStatus.initial,
    this.errorMessage,
    this.successMessage,
  });

  ForgotPasswordState copyWith({
    ForgotPasswordStatus? status,
    String? errorMessage,
    String? successMessage,
  }) {
    return ForgotPasswordState(
      status: status ?? this.status,
      errorMessage: errorMessage,
      successMessage: successMessage,
    );
  }

  @override
  List<Object?> get props => [status, errorMessage, successMessage];
}
