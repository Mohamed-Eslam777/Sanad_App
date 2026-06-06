import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile_app/core/services/websocket_service.dart';
import 'package:mobile_app/features/volunteer/data/repositories/volunteer_repository.dart';
import 'package:mobile_app/features/volunteer/logic/cubit/volunteer_dashboard_state.dart';
import 'package:mobile_app/shared/models/user_model.dart';
import 'package:mobile_app/shared/models/help_request_model.dart';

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
        super(const VolunteerDashboardLoading()) {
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
    emit(const VolunteerDashboardLoading());

    final requestsFuture = _repository.getActiveAndAcceptedRequests(currentUser.id);
    final ratingFuture = _repository.getVolunteerRating(currentUser.id);

    final results = await Future.wait([requestsFuture, ratingFuture]);

    final requestsResult = results[0] as VolunteerResult<List<dynamic>>;
    final ratingResult = results[1] as VolunteerResult<dynamic>;

    if (isClosed) return;

    if (requestsResult.isSuccess) {
      final ratingData = (ratingResult.isSuccess && ratingResult.data is VolunteerRatingData)
          ? ratingResult.data as VolunteerRatingData
          : null;
      final reqs = requestsResult.data as List<dynamic> == [] ? [] : List.from(requestsResult.data!);

      if (reqs.isEmpty) {
        emit(VolunteerDashboardEmpty(
          averageRating: ratingData?.averageRating,
          totalRatings: ratingData?.totalRatings ?? 0,
        ));
      } else {
        emit(VolunteerDashboardLoaded(
          requests: reqs.cast<HelpRequestModel>(),
          averageRating: ratingData?.averageRating,
          totalRatings: ratingData?.totalRatings ?? 0,
        ));
      }
    } else {
      emit(VolunteerDashboardError(errorMessage: requestsResult.errorMessage ?? 'Error fetching data'));
    }
  }

  Future<void> refreshRequests() async {
    final result = await _repository.getActiveAndAcceptedRequests(currentUser.id);
    if (isClosed) return;
    if (result.isSuccess) {
      final reqs = result.data as List<dynamic>? ?? [];
      final castReqs = reqs.cast<HelpRequestModel>();

      double? avg;
      int total = 0;
      if (state is VolunteerDashboardLoaded) {
        avg = (state as VolunteerDashboardLoaded).averageRating;
        total = (state as VolunteerDashboardLoaded).totalRatings;
      } else if (state is VolunteerDashboardEmpty) {
        avg = (state as VolunteerDashboardEmpty).averageRating;
        total = (state as VolunteerDashboardEmpty).totalRatings;
      }

      if (castReqs.isEmpty) {
        emit(VolunteerDashboardEmpty(averageRating: avg, totalRatings: total));
      } else {
        emit(VolunteerDashboardLoaded(requests: castReqs, averageRating: avg, totalRatings: total));
      }
    }
  }

  Future<void> acceptRequest(int requestId) async {
    final result = await _repository.acceptRequest(requestId, currentUser.id);
    if (isClosed) return;

    if (result.isSuccess) {
      if (state is VolunteerDashboardLoaded) {
        emit((state as VolunteerDashboardLoaded).copyWith(successMessage: 'Request accepted successfully!'));
      } else if (state is VolunteerDashboardEmpty) {
        emit((state as VolunteerDashboardEmpty).copyWith(successMessage: 'Request accepted successfully!'));
      }
      await refreshRequests();
    } else {
      if (state is VolunteerDashboardLoaded) {
        emit((state as VolunteerDashboardLoaded).copyWith(errorMessage: result.errorMessage));
      } else if (state is VolunteerDashboardEmpty) {
        emit((state as VolunteerDashboardEmpty).copyWith(errorMessage: result.errorMessage));
      } else {
        emit(VolunteerDashboardError(errorMessage: result.errorMessage ?? 'Error accepting request'));
      }
    }
  }

  void clearMessages() {
    if (state is VolunteerDashboardLoaded) {
      emit((state as VolunteerDashboardLoaded).copyWith(clearError: true, clearSuccess: true));
    } else if (state is VolunteerDashboardEmpty) {
      emit((state as VolunteerDashboardEmpty).copyWith(clearError: true, clearSuccess: true));
    }
  }

  @override
  Future<void> close() {
    _wsService.disconnect();
    return super.close();
  }
}
