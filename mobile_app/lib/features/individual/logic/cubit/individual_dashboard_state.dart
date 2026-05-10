import 'package:equatable/equatable.dart';
import 'package:mobile_app/shared/models/help_request_model.dart';

sealed class IndividualDashboardState extends Equatable {
  final String? errorMessage;
  final String? successMessage;

  const IndividualDashboardState({this.errorMessage, this.successMessage});

  @override
  List<Object?> get props => [errorMessage, successMessage];
}

class IndividualDashboardLoading extends IndividualDashboardState {
  const IndividualDashboardLoading({super.errorMessage, super.successMessage});
}

class IndividualDashboardLoaded extends IndividualDashboardState {
  final List<HelpRequestModel> requests;

  const IndividualDashboardLoaded({
    required this.requests,
    super.errorMessage,
    super.successMessage,
  });

  @override
  List<Object?> get props => [requests, errorMessage, successMessage];

  IndividualDashboardLoaded copyWith({
    List<HelpRequestModel>? requests,
    String? errorMessage,
    String? successMessage,
    bool clearError = false,
    bool clearSuccess = false,
  }) {
    return IndividualDashboardLoaded(
      requests: requests ?? this.requests,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage: clearSuccess ? null : (successMessage ?? this.successMessage),
    );
  }
}

class IndividualDashboardEmpty extends IndividualDashboardState {
  const IndividualDashboardEmpty({super.errorMessage, super.successMessage});

  IndividualDashboardEmpty copyWith({
    String? errorMessage,
    String? successMessage,
    bool clearError = false,
    bool clearSuccess = false,
  }) {
    return IndividualDashboardEmpty(
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage: clearSuccess ? null : (successMessage ?? this.successMessage),
    );
  }
}

class IndividualDashboardError extends IndividualDashboardState {
  const IndividualDashboardError({required String errorMessage})
      : super(errorMessage: errorMessage);
}
