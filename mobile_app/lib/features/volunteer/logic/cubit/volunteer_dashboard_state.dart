import 'package:equatable/equatable.dart';
import 'package:mobile_app/shared/models/help_request_model.dart';

enum VolunteerDashboardStatus { loading, loaded, error }

class VolunteerDashboardState extends Equatable {
  final VolunteerDashboardStatus status;
  final List<HelpRequestModel> requests;
  final double? averageRating;
  final int totalRatings;
  final String? errorMessage;
  final String? successMessage;

  const VolunteerDashboardState({
    this.status = VolunteerDashboardStatus.loading,
    this.requests = const [],
    this.averageRating,
    this.totalRatings = 0,
    this.errorMessage,
    this.successMessage,
  });

  VolunteerDashboardState copyWith({
    VolunteerDashboardStatus? status,
    List<HelpRequestModel>? requests,
    double? averageRating,
    int? totalRatings,
    String? errorMessage,
    String? successMessage,
    bool clearError = false,
    bool clearSuccess = false,
  }) {
    return VolunteerDashboardState(
      status: status ?? this.status,
      requests: requests ?? this.requests,
      averageRating: averageRating ?? this.averageRating,
      totalRatings: totalRatings ?? this.totalRatings,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage: clearSuccess ? null : (successMessage ?? this.successMessage),
    );
  }

  @override
  List<Object?> get props => [status, requests, averageRating, totalRatings, errorMessage, successMessage];
}
