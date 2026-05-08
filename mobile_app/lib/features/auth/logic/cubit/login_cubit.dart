import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:mobile_app/features/auth/data/repositories/auth_repository.dart';
import 'package:mobile_app/features/auth/logic/cubit/login_state.dart';
import 'package:mobile_app/shared/models/user_model.dart';

/// Manages login business logic.
///
/// The UI dispatches [login] and reacts to [LoginState] changes
/// via `BlocConsumer`.
class LoginCubit extends Cubit<LoginState> {
  final AuthRepository _repository;

  LoginCubit({required AuthRepository repository})
      : _repository = repository,
        super(const LoginState());

  /// Attempts to log in with [email] and [password].
  ///
  /// Emits [LoginStatus.loading] → [success], [failure], or [banned].
  Future<void> login({
    required String email,
    required String password,
  }) async {
    emit(state.copyWith(status: LoginStatus.loading));

    final result = await _repository.login(
      email: email,
      password: password,
    );

    if (result.isBanned) {
      emit(state.copyWith(status: LoginStatus.banned));
      return;
    }

    if (result.isSuccess && result.data != null) {
      final user = UserModel.fromJson(result.data!);
      emit(state.copyWith(status: LoginStatus.success, user: user));
    } else {
      emit(state.copyWith(
        status: LoginStatus.failure,
        errorMessage: result.errorMessage ?? 'login_failed',
      ));
    }
  }

  /// Returns the cubit to its idle state after the UI has handled
  /// a success or failure.
  void resetStatus() {
    emit(const LoginState());
  }
}
