import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile_app/features/admin/data/repositories/admin_repository.dart';
import 'package:mobile_app/features/admin/logic/cubit/admin_dashboard_state.dart';

class AdminDashboardCubit extends Cubit<AdminDashboardState> {
  final AdminRepository _repository;

  AdminDashboardCubit({required AdminRepository repository})
      : _repository = repository,
        super(const AdminDashboardState()) {
    fetchData();
  }

  Future<void> fetchData() async {
    emit(state.copyWith(status: AdminDashboardStatus.loading));

    final result = await _repository.fetchDashboardData();

    if (result.isSuccess) {
      emit(state.copyWith(
        status: AdminDashboardStatus.loaded,
        volunteers: result.data!.volunteers,
        individuals: result.data!.individuals,
        statistics: result.data!.statistics,
      ));
    } else {
      emit(state.copyWith(
        status: AdminDashboardStatus.error,
        errorMessage: result.error,
      ));
    }
  }

  Future<void> toggleUserStatus(int userId, bool isCurrentlyActive) async {
    // We don't necessarily show a full-screen loader, just keep current state
    final result = await _repository.toggleUserStatus(userId);

    if (result.isSuccess) {
      emit(state.copyWith(
        successMessage: isCurrentlyActive ? 'تم حظر المستخدم بنجاح' : 'تم فك حظر المستخدم بنجاح',
      ));
      // Refresh the data to reflect changes
      fetchData();
    } else {
      emit(state.copyWith(
        errorMessage: result.error,
      ));
    }
  }

  Future<void> deleteUser(int userId) async {
    emit(state.copyWith(status: AdminDashboardStatus.loading));

    final result = await _repository.deleteUser(userId);

    if (result.isSuccess) {
      emit(state.copyWith(
        successMessage: 'تم حذف المستخدم بنجاح',
      ));
      // Refresh the data to reflect changes
      fetchData();
    } else {
      emit(state.copyWith(
        status: AdminDashboardStatus.loaded, // revert to loaded
        errorMessage: result.error,
      ));
    }
  }

  void clearMessages() {
    emit(state.copyWith(clearError: true, clearSuccess: true));
  }
}
