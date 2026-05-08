import 'package:equatable/equatable.dart';
import 'package:mobile_app/shared/models/help_request_model.dart';

enum IndividualDashboardStatus { initial, loading, loaded, error }

class IndividualDashboardState extends Equatable {
  final IndividualDashboardStatus status;
  final List<HelpRequestModel> requests;
  final String? errorMessage;
  final String? successMessage;

  const IndividualDashboardState({
    this.status = IndividualDashboardStatus.initial,
    this.requests = const [],
    this.errorMessage,
    this.successMessage,
  });

  IndividualDashboardState copyWith({
    IndividualDashboardStatus? status,
    List<HelpRequestModel>? requests,
    String? errorMessage,
    String? successMessage,
    bool clearError = false,
    bool clearSuccess = false,
  }) {
    return IndividualDashboardState(
      status: status ?? this.status,
      requests: requests ?? this.requests,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage: clearSuccess ? null : (successMessage ?? this.successMessage),
    );
  }

  @override
  List<Object?> get props => [status, requests, errorMessage, successMessage];
}
