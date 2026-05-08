import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile_app/core/services/websocket_service.dart';
import 'package:mobile_app/features/volunteer/data/repositories/volunteer_repository.dart';
import 'package:mobile_app/features/volunteer/logic/cubit/volunteer_map_state.dart';
import 'package:mobile_app/shared/models/help_request_model.dart';
import 'package:mobile_app/shared/models/user_model.dart';

class VolunteerMapCubit extends Cubit<VolunteerMapState> {
  final VolunteerRepository _repository;
  final WebSocketService _wsService;
  final UserModel currentUser;

  VolunteerMapCubit({
    required VolunteerRepository repository,
    required WebSocketService wsService,
    required this.currentUser,
  })  : _repository = repository,
        _wsService = wsService,
        super(const VolunteerMapState()) {
    _init();
  }

  Future<void> _init() async {
    await fetchActiveRequests();

    // Standardize WebSocket handling using WebSocketService
    _wsService.onMessageReceived = (message) {
      if (message['type'] == 'new_help_request') {
        try {
          final payload = (message['data'] ?? message) as Map<String, dynamic>;
          final req = HelpRequestModel.fromJson(payload);
          _handleNewRequest(req);
        } catch (e) {
          debugPrint('WS parse error: $e');
        }
      }
    };

    _wsService.onError = (error) {
      debugPrint('WebSocket error: $error');
    };

    await _wsService.connect(currentUser.id);
  }

  Future<void> fetchActiveRequests() async {
    emit(state.copyWith(status: VolunteerMapStatus.loading));

    final result = await _repository.getActiveRequests();

    if (isClosed) return;

    if (result.isSuccess) {
      emit(state.copyWith(
        status: VolunteerMapStatus.loaded,
        requests: result.data ?? [],
      ));
    } else {
      emit(state.copyWith(
        status: VolunteerMapStatus.error,
        errorMessage: result.errorMessage,
      ));
    }
  }

  void _handleNewRequest(HelpRequestModel newReq) {
    if (isClosed) return;
    if (!newReq.hasCoordinates) return;

    final updatedRequests = List<HelpRequestModel>.from(state.requests)
      ..removeWhere((r) => r.id == newReq.id)
      ..add(newReq);

    emit(state.copyWith(
      requests: updatedRequests,
      newRequest: newReq, // Set this to trigger the snackbar listener
    ));
  }

  void clearMessages() {
    emit(state.copyWith(clearError: true, clearNewRequest: true));
  }

  @override
  Future<void> close() {
    _wsService.disconnect();
    return super.close();
  }
}
