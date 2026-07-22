import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile_app/core/services/websocket_service.dart';
import 'package:mobile_app/features/individual/data/repositories/individual_repository.dart';
import 'package:mobile_app/features/individual/logic/cubit/individual_dashboard_state.dart';
import 'package:mobile_app/shared/models/user_model.dart';
import 'package:mobile_app/shared/models/help_request_model.dart';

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
        super(const IndividualDashboardLoading()) {
    _initWebSocket();
    fetchDashboardData();
  }

  void _initWebSocket() {
    _wsService.onConnected = () {
      if (!isClosed) {
        if (state is IndividualDashboardLoaded) {
          emit((state as IndividualDashboardLoaded).copyWith(successMessage: 'تم تفعيل الإشعارات المباشرة', clearError: true));
        } else if (state is IndividualDashboardEmpty) {
          emit((state as IndividualDashboardEmpty).copyWith(successMessage: 'تم تفعيل الإشعارات المباشرة', clearError: true));
        }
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

    _wsService.connect(_currentUser.id);
  }

  Future<void> fetchDashboardData() async {
    emit(const IndividualDashboardLoading());

    final result = await _repository.fetchMyRequests(_currentUser.id);

    if (result.isSuccess) {
      final reqs = result.data ?? <HelpRequestModel>[];
      if (reqs.isEmpty) {
        emit(const IndividualDashboardEmpty());
      } else {
        emit(IndividualDashboardLoaded(requests: reqs));
      }
    } else {
      emit(IndividualDashboardError(errorMessage: result.error ?? 'Error fetching data'));
    }
  }

  Future<void> createHelpRequest({
    required String requestType,
    required String description,
    required String location,
    double? latitude,
    double? longitude,
  }) async {
    emit(const IndividualDashboardLoading());

    final result = await _repository.createHelpRequest(
      individualId: _currentUser.id,
      requestType: requestType,
      description: description,
      location: location,
      latitude: latitude,
      longitude: longitude,
    );

    if (result.isSuccess) {
      await fetchDashboardData();
      if (state is IndividualDashboardLoaded) {
        emit((state as IndividualDashboardLoaded).copyWith(successMessage: 'تم إنشاء طلب المساعدة بنجاح'));
      } else if (state is IndividualDashboardEmpty) {
        emit((state as IndividualDashboardEmpty).copyWith(successMessage: 'تم إنشاء طلب المساعدة بنجاح'));
      }
    } else {
      emit(IndividualDashboardError(errorMessage: result.error ?? 'Error creating request'));
      await fetchDashboardData();
    }
  }

  Future<void> cancelRequest(int requestId) async {
    emit(const IndividualDashboardLoading());

    final result = await _repository.cancelRequest(requestId, _currentUser.id);

    if (result.isSuccess) {
      await fetchDashboardData();
      if (state is IndividualDashboardLoaded) {
        emit((state as IndividualDashboardLoaded).copyWith(successMessage: 'تم إلغاء الطلب بنجاح'));
      } else if (state is IndividualDashboardEmpty) {
        emit((state as IndividualDashboardEmpty).copyWith(successMessage: 'تم إلغاء الطلب بنجاح'));
      }
    } else {
      emit(IndividualDashboardError(errorMessage: result.error ?? 'Error cancelling request'));
      await fetchDashboardData();
    }
  }

  Future<void> respondToVolunteer(int requestId, String action) async {
    emit(const IndividualDashboardLoading());

    final result = await _repository.respondToVolunteer(requestId, action);

    if (result.isSuccess) {
      await fetchDashboardData();
      if (state is IndividualDashboardLoaded) {
        emit((state as IndividualDashboardLoaded).copyWith(
            successMessage: action == 'accept' ? 'تم قبول عرض المتطوع' : 'تم رفض عرض المتطوع'));
      } else if (state is IndividualDashboardEmpty) {
        emit((state as IndividualDashboardEmpty).copyWith(
            successMessage: action == 'accept' ? 'تم قبول عرض المتطوع' : 'تم رفض عرض المتطوع'));
      }
    } else {
      emit(IndividualDashboardError(errorMessage: result.error ?? 'Error responding to volunteer'));
      await fetchDashboardData();
    }
  }

  Future<void> completeRequest(int requestId) async {
    emit(const IndividualDashboardLoading());

    final result = await _repository.completeRequest(requestId);

    if (result.isSuccess) {
      await fetchDashboardData();
      if (state is IndividualDashboardLoaded) {
        emit((state as IndividualDashboardLoaded).copyWith(successMessage: 'تم إكمال الطلب بنجاح'));
      } else if (state is IndividualDashboardEmpty) {
        emit((state as IndividualDashboardEmpty).copyWith(successMessage: 'تم إكمال الطلب بنجاح'));
      }
    } else {
      emit(IndividualDashboardError(errorMessage: result.error ?? 'Error completing request'));
      await fetchDashboardData();
    }
  }

  void clearMessages() {
    if (state is IndividualDashboardLoaded) {
      emit((state as IndividualDashboardLoaded).copyWith(clearError: true, clearSuccess: true));
    } else if (state is IndividualDashboardEmpty) {
      emit((state as IndividualDashboardEmpty).copyWith(clearError: true, clearSuccess: true));
    }
  }
}
