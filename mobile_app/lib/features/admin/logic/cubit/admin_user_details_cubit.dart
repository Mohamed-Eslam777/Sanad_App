import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile_app/features/admin/data/repositories/admin_repository.dart';
import 'package:mobile_app/features/admin/logic/cubit/admin_user_details_state.dart';

class AdminUserDetailsCubit extends Cubit<AdminUserDetailsState> {
  final AdminRepository _repository;
  final int userId;

  AdminUserDetailsCubit({
    required AdminRepository repository,
    required this.userId,
  })  : _repository = repository,
        super(const AdminUserDetailsState()) {
    fetchUserDetails();
  }

  Future<void> fetchUserDetails() async {
    emit(state.copyWith(status: AdminUserDetailsStatus.loading, clearError: true));

    final result = await _repository.fetchUserDetails(userId);

    if (result.isSuccess) {
      emit(state.copyWith(
        status: AdminUserDetailsStatus.loaded,
        userDetails: result.data,
      ));
    } else {
      emit(state.copyWith(
        status: AdminUserDetailsStatus.error,
        errorMessage: result.error,
      ));
    }
  }

  void clearError() {
    emit(state.copyWith(clearError: true));
  }

  void clearSuccess() {
    emit(state.copyWith(clearSuccess: true));
  }

  Future<void> verifyVolunteer(int userId) async {
    final result = await _repository.verifyVolunteer(userId);

    if (result.isSuccess) {
      emit(state.copyWith(successMessage: 'تم توثيق المتطوع بنجاح'));
      // Refresh so is_verified reflects the new value
      fetchUserDetails();
    } else {
      emit(state.copyWith(errorMessage: result.error));
    }
  }
}
