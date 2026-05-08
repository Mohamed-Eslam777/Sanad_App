import 'package:equatable/equatable.dart';
import 'package:mobile_app/shared/models/help_request_model.dart';

enum VolunteerMapStatus { loading, loaded, error }

class VolunteerMapState extends Equatable {
  final VolunteerMapStatus status;
  final List<HelpRequestModel> requests;
  final String? errorMessage;
  final HelpRequestModel? newRequest; // Used to trigger snackbar notifications

  const VolunteerMapState({
    this.status = VolunteerMapStatus.loading,
    this.requests = const [],
    this.errorMessage,
    this.newRequest,
  });

  VolunteerMapState copyWith({
    VolunteerMapStatus? status,
    List<HelpRequestModel>? requests,
    String? errorMessage,
    HelpRequestModel? newRequest,
    bool clearError = false,
    bool clearNewRequest = false,
  }) {
    return VolunteerMapState(
      status: status ?? this.status,
      requests: requests ?? this.requests,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      newRequest: clearNewRequest ? null : (newRequest ?? this.newRequest),
    );
  }

  @override
  List<Object?> get props => [status, requests, errorMessage, newRequest];
}
