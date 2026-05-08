import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile_app/core/services/websocket_service.dart';
import 'package:mobile_app/features/individual/data/repositories/individual_repository.dart';
import 'package:mobile_app/features/individual/logic/cubit/individual_dashboard_state.dart';
import 'package:mobile_app/shared/models/user_model.dart';

class IndividualDashboardCubit extends Cubit<IndividualDashboardState> {
  final IndividualRepository _repository;
  final WebSocketService _wsService;
  final UserModel _currentUser;

  IndividualDashboardCubit({
    required IndividualRepository repository,
    required WebSocketService wsService,
    required UserModel currentUser,
  })  : _repository = repository,
        _wsService = wsService,
        _currentUser = currentUser,
        super(const IndividualDashboardState()) {
    _initWebSocket();
    fetchDashboardData();
  }

  void _initWebSocket() {
    _wsService.onConnected = () {
      if (!isClosed) {
        emit(state.copyWith(successMessage: 'تم تفعيل الإشعارات المباشرة', clearError: true));
      }
    };

    _wsService.onMessageReceived = (message) {
      if (message['type'] == 'volunteer_offered' ||
          message['type'] == 'request_status_changed' ||
          message['type'] == 'request_accepted' ||
          message['type'] == 'request_completed') {
        fetchDashboardData();
      }
    };

    // Ensure connection is established for the current user
    _wsService.connect(_currentUser.id);
  }

  Future<void> fetchDashboardData() async {
    emit(state.copyWith(status: IndividualDashboardStatus.loading));

    final result = await _repository.fetchMyRequests(_currentUser.id);

    if (result.isSuccess) {
      emit(state.copyWith(
        status: IndividualDashboardStatus.loaded,
        requests: result.data!,
      ));
    } else {
      emit(state.copyWith(
        status: IndividualDashboardStatus.error,
        errorMessage: result.error,
      ));
    }
  }

  Future<void> createHelpRequest({
    required String requestType,
    required String description,
    required String location,
    double? latitude,
    double? longitude,
  }) async {
    emit(state.copyWith(status: IndividualDashboardStatus.loading));

    final result = await _repository.createHelpRequest(
      individualId: _currentUser.id,
      requestType: requestType,
      description: description,
      location: location,
      latitude: latitude,
      longitude: longitude,
    );

    if (result.isSuccess) {
      emit(state.copyWith(
        successMessage: 'تم إنشاء طلب المساعدة بنجاح',
      ));
      fetchDashboardData(); // Refresh list
    } else {
      emit(state.copyWith(
        status: IndividualDashboardStatus.loaded, // revert to loaded
        errorMessage: result.error,
      ));
    }
  }

  Future<void> cancelRequest(int requestId) async {
    emit(state.copyWith(status: IndividualDashboardStatus.loading));

    final result = await _repository.cancelRequest(requestId, _currentUser.id);

    if (result.isSuccess) {
      emit(state.copyWith(
        successMessage: 'تم إلغاء الطلب بنجاح',
      ));
      fetchDashboardData();
    } else {
      emit(state.copyWith(
        status: IndividualDashboardStatus.loaded,
        errorMessage: result.error,
      ));
    }
  }

  Future<void> respondToVolunteer(int requestId, String action) async {
    emit(state.copyWith(status: IndividualDashboardStatus.loading));

    final result = await _repository.respondToVolunteer(requestId, action);

    if (result.isSuccess) {
      emit(state.copyWith(
        successMessage: action == 'accept' ? 'تم قبول عرض المتطوع' : 'تم رفض عرض المتطوع',
      ));
      fetchDashboardData();
    } else {
      emit(state.copyWith(
        status: IndividualDashboardStatus.loaded,
        errorMessage: result.error,
      ));
    }
  }

  Future<void> completeRequest(int requestId) async {
    emit(state.copyWith(status: IndividualDashboardStatus.loading));

    final result = await _repository.completeRequest(requestId);

    if (result.isSuccess) {
      fetchDashboardData();
    } else {
      emit(state.copyWith(
        status: IndividualDashboardStatus.loaded,
        errorMessage: result.error,
      ));
    }
  }

  void clearMessages() {
    emit(state.copyWith(clearError: true, clearSuccess: true));
  }

  @override
  Future<void> close() {
    // Only disconnect if we truly want to stop websocket everywhere,
    // usually handled by auth logout.
    return super.close();
  }
}
