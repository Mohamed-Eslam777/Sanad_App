import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:mobile_app/features/auth/data/repositories/auth_repository.dart';
import 'package:mobile_app/features/auth/logic/cubit/forgot_password_state.dart';

/// Manages the entire forgot-password flow:
/// 1. Send OTP → 2. Verify OTP → 3. Reset password.
///
/// A single cubit instance is shared across the three forgot-password
/// screens so that phone + OTP context is retained.
class ForgotPasswordCubit extends Cubit<ForgotPasswordState> {
  final AuthRepository _repository;

  ForgotPasswordCubit({required AuthRepository repository})
      : _repository = repository,
        super(const ForgotPasswordState());

  // ── Step 1: Send OTP ──────────────────────────────────────────────────

  /// Sends an OTP to [phone].
  ///
  /// Emits [ForgotPasswordStatus.otpSent] on success.
  Future<void> sendOtp({required String phone}) async {
    emit(state.copyWith(status: ForgotPasswordStatus.loading));

    final result = await _repository.sendOtp(phone: phone);

    if (result.isSuccess) {
      emit(state.copyWith(
        status: ForgotPasswordStatus.otpSent,
        successMessage: result.data,
      ));
    } else {
      emit(state.copyWith(
        status: ForgotPasswordStatus.failure,
        errorMessage: result.errorMessage,
      ));
    }
  }

  // ── Step 2: Verify OTP ────────────────────────────────────────────────

  /// Verifies [otpCode] for [phone].
  ///
  /// Emits [ForgotPasswordStatus.otpVerified] on success.
  Future<void> verifyOtp({
    required String phone,
    required String otpCode,
  }) async {
    emit(state.copyWith(status: ForgotPasswordStatus.loading));

    final result = await _repository.verifyOtp(
      phone: phone,
      otpCode: otpCode,
    );

    if (result.isSuccess) {
      emit(state.copyWith(status: ForgotPasswordStatus.otpVerified));
    } else {
      emit(state.copyWith(
        status: ForgotPasswordStatus.failure,
        errorMessage: result.errorMessage,
      ));
    }
  }

  // ── Step 3: Reset Password ────────────────────────────────────────────

  /// Resets the password for [phone] using [otpCode].
  ///
  /// Emits [ForgotPasswordStatus.passwordReset] on success.
  Future<void> resetPassword({
    required String phone,
    required String otpCode,
    required String newPassword,
  }) async {
    emit(state.copyWith(status: ForgotPasswordStatus.loading));

    final result = await _repository.resetPassword(
      phone: phone,
      otpCode: otpCode,
      newPassword: newPassword,
    );

    if (result.isSuccess) {
      emit(state.copyWith(
        status: ForgotPasswordStatus.passwordReset,
        successMessage: result.data,
      ));
    } else {
      emit(state.copyWith(
        status: ForgotPasswordStatus.failure,
        errorMessage: result.errorMessage,
      ));
    }
  }

  /// Returns the cubit to its idle state.
  void resetStatus() {
    emit(const ForgotPasswordState());
  }
}
