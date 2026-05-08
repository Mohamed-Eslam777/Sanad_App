import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile_app/core/services/websocket_service.dart';
import 'package:mobile_app/features/volunteer/data/repositories/volunteer_repository.dart';
import 'package:mobile_app/features/volunteer/logic/cubit/volunteer_dashboard_state.dart';
import 'package:mobile_app/shared/models/user_model.dart';

class VolunteerDashboardCubit extends Cubit<VolunteerDashboardState> {
  final VolunteerRepository _repository;
  final WebSocketService _wsService;
  final UserModel currentUser;

  VolunteerDashboardCubit({
    required VolunteerRepository repository,
    required WebSocketService wsService,
    required this.currentUser,
  })  : _repository = repository,
        _wsService = wsService,
        super(const VolunteerDashboardState()) {
    _init();
  }

  Future<void> _init() async {
    await fetchDashboardData();

    // Set up WebSocket callbacks for realtime updates
    _wsService.onMessageReceived = (message) {
      if (message['type'] == 'new_help_request') {
        refreshRequests();
      }
    };
    _wsService.onError = (error) {
      debugPrint('WebSocket error: $error');
    };

    await _wsService.connect(currentUser.id);
  }

  Future<void> fetchDashboardData() async {
    emit(state.copyWith(status: VolunteerDashboardStatus.loading));

    final requestsFuture = _repository.getActiveAndAcceptedRequests(currentUser.id);
    final ratingFuture = _repository.getVolunteerRating(currentUser.id);

    final results = await Future.wait([requestsFuture, ratingFuture]);

    final requestsResult = results[0] as VolunteerResult<List<dynamic>>; // Dart generic erasure workaround for Future.wait
    final ratingResult = results[1] as VolunteerResult<dynamic>;

    if (isClosed) return;

    if (requestsResult.isSuccess) {
      final ratingData = ratingResult.isSuccess ? ratingResult.data as VolunteerRatingData : null;
      emit(state.copyWith(
        status: VolunteerDashboardStatus.loaded,
        requests: requestsResult.data as List<dynamic> == [] ? [] : List.from(requestsResult.data!),
        averageRating: ratingData?.averageRating,
        totalRatings: ratingData?.totalRatings ?? 0,
      ));
    } else {
      emit(state.copyWith(
        status: VolunteerDashboardStatus.error,
        errorMessage: requestsResult.errorMessage,
      ));
    }
  }

  Future<void> refreshRequests() async {
    final result = await _repository.getActiveAndAcceptedRequests(currentUser.id);
    if (isClosed) return;
    if (result.isSuccess) {
      emit(state.copyWith(requests: result.data));
    }
  }

  Future<void> acceptRequest(int requestId) async {
    // Optimistically could update UI, but reloading is safer
    final result = await _repository.acceptRequest(requestId, currentUser.id);
    if (isClosed) return;
    
    if (result.isSuccess) {
      emit(state.copyWith(successMessage: 'Request accepted successfully!'));
      await refreshRequests();
    } else {
      emit(state.copyWith(errorMessage: result.errorMessage));
    }
  }

  void clearMessages() {
    emit(state.copyWith(clearError: true, clearSuccess: true));
  }

  @override
  Future<void> close() {
    _wsService.disconnect();
    return super.close();
  }
}
