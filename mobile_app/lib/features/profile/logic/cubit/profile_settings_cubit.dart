import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import 'package:mobile_app/features/profile/data/repositories/profile_repository.dart';
import 'package:mobile_app/features/profile/logic/cubit/profile_settings_state.dart';

/// Manages profile-settings business logic (update & delete).
///
/// The UI dispatches intentions (e.g. [updateProfile], [deleteAccount])
/// and reacts to [ProfileSettingsState] changes via `BlocConsumer`.
class ProfileSettingsCubit extends Cubit<ProfileSettingsState> {
  final ProfileRepository _repository;

  ProfileSettingsCubit({required ProfileRepository repository})
      : _repository = repository,
        super(const ProfileSettingsState());

  // ── Validation helpers (pure, no BuildContext) ────────────────────────

  static bool isValidPhone(String phone) {
    return RegExp(r'^01[0-2,5]{1}[0-9]{8}$').hasMatch(phone);
  }

  static bool isPasswordValid(String password) => password.length >= 6;

  // ── Update Profile ────────────────────────────────────────────────────

  /// Validates inputs then delegates to [ProfileRepository.updateProfile].
  ///
  /// Emits [ProfileSettingsStatus.loading] → [success] or [failure].
  Future<void> updateProfile({
    required int userId,
    required String currentPhone,
    required String newPhone,
    required String password,
    required String confirmPassword,
    XFile? selfieFile,
  }) async {
    // ── client-side validation ──
    if (newPhone.isNotEmpty && !isValidPhone(newPhone)) {
      emit(state.copyWith(
        status: ProfileSettingsStatus.failure,
        errorMessage: 'invalid_phone',
      ));
      return;
    }

    if (password.isNotEmpty) {
      if (!isPasswordValid(password)) {
        emit(state.copyWith(
          status: ProfileSettingsStatus.failure,
          errorMessage: 'password_too_short',
        ));
        return;
      }
      if (password != confirmPassword) {
        emit(state.copyWith(
          status: ProfileSettingsStatus.failure,
          errorMessage: 'password_mismatch',
        ));
        return;
      }
    }

    emit(state.copyWith(status: ProfileSettingsStatus.loading));

    final result = await _repository.updateProfile(
      userId: userId,
      currentPhone: currentPhone,
      newPhone: newPhone.isEmpty ? null : newPhone,
      newPassword: password.isEmpty ? null : password,
      selfieFile: selfieFile,
    );

    if (result.isSuccess) {
      emit(state.copyWith(status: ProfileSettingsStatus.success));
    } else {
      emit(state.copyWith(
        status: ProfileSettingsStatus.failure,
        errorMessage: result.errorMessage,
      ));
    }
  }

  // ── Delete Account ────────────────────────────────────────────────────

  /// Permanently deletes the user account.
  ///
  /// Emits [ProfileSettingsStatus.accountDeleted] on success so the UI
  /// can navigate to the login screen.
  Future<void> deleteAccount({required int userId}) async {
    emit(state.copyWith(status: ProfileSettingsStatus.loading));

    final result = await _repository.deleteAccount(userId: userId);

    if (result.isSuccess) {
      emit(state.copyWith(status: ProfileSettingsStatus.accountDeleted));
    } else {
      emit(state.copyWith(
        status: ProfileSettingsStatus.failure,
        errorMessage: result.errorMessage,
      ));
    }
  }

  // ── Reset ─────────────────────────────────────────────────────────────

  /// Returns the cubit to its idle state after the UI has handled
  /// a success or failure (e.g. dismissed a snackbar).
  void resetStatus() {
    emit(const ProfileSettingsState());
  }
}
