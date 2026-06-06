import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import 'package:mobile_app/features/auth/data/repositories/auth_repository.dart';
import 'package:mobile_app/features/auth/logic/cubit/register_state.dart';

/// Manages registration business logic.
///
/// Owns validation and delegates the multipart HTTP request to
/// [AuthRepository]. The UI remains responsible for ephemeral
/// form state (text controllers, page navigation, voice flow).
class RegisterCubit extends Cubit<RegisterState> {
  final AuthRepository _repository;

  RegisterCubit({required AuthRepository repository})
      : _repository = repository,
        super(const RegisterState());

  // ── Validation helpers ────────────────────────────────────────────────

  static bool isValidPhone(String phone) {
    return RegExp(r'^01[0-2,5]{1}[0-9]{8}$').hasMatch(phone);
  }

  /// Resolves the Arabic disability label from the key.
  static String resolveDisabilityValue(
    String? selectedKey,
    String customText,
  ) {
    if (selectedKey == null) return '';
    const map = {
      'physical': 'حركية',
      'visual': 'بصرية',
      'hearing': 'سمعية',
      'mental': 'عقلية',
      'learning': 'صعوبات تعلم',
    };
    if (selectedKey == 'other') return customText;
    return map[selectedKey] ?? '';
  }

  // ── Register ──────────────────────────────────────────────────────────

  /// Validates critical inputs then delegates to [AuthRepository.register].
  ///
  /// Emits [RegisterStatus.loading] → [success] or [failure].
  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String role,
    required String phone,
    required String age,
    required String gender,
    required String disabilityType,
    required XFile? idCardImage,
    required XFile? selfieImage,
  }) async {
    // ── client-side validation ──
    if (!isValidPhone(phone)) {
      emit(state.copyWith(
        status: RegisterStatus.failure,
        errorMessage: 'invalid_phone',
      ));
      return;
    }

    if (idCardImage == null || selfieImage == null) {
      emit(state.copyWith(
        status: RegisterStatus.failure,
        errorMessage: 'media_required',
      ));
      return;
    }

    emit(state.copyWith(status: RegisterStatus.loading));

    final result = await _repository.register(
      name: name,
      email: email,
      password: password,
      role: role,
      phone: phone,
      age: age,
      gender: gender,
      disabilityType: disabilityType,
      idCardImage: idCardImage,
      selfieImage: selfieImage,
    );

    if (result.isSuccess) {
      emit(state.copyWith(status: RegisterStatus.success));
    } else {
      debugPrint('REGISTER CUBIT ERROR: ${result.errorMessage}');
      emit(state.copyWith(
        status: RegisterStatus.failure,
        errorMessage: result.errorMessage ?? 'register_failed',
      ));
    }
  }

  /// Returns the cubit to its idle state.
  void resetStatus() {
    emit(const RegisterState());
  }
}
