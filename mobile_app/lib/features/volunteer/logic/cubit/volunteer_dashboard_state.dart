import 'package:equatable/equatable.dart';
import 'package:mobile_app/shared/models/help_request_model.dart';

sealed class VolunteerDashboardState extends Equatable {
  final String? errorMessage;
  final String? successMessage;

  const VolunteerDashboardState({this.errorMessage, this.successMessage});

  @override
  List<Object?> get props => [errorMessage, successMessage];
}

class VolunteerDashboardLoading extends VolunteerDashboardState {
  const VolunteerDashboardLoading({super.errorMessage, super.successMessage});
}

class VolunteerDashboardLoaded extends VolunteerDashboardState {
  final List<HelpRequestModel> requests;
  final double? averageRating;
  final int totalRatings;

  const VolunteerDashboardLoaded({
    required this.requests,
    this.averageRating,
    this.totalRatings = 0,
    super.errorMessage,
    super.successMessage,
  });

  @override
  List<Object?> get props => [requests, averageRating, totalRatings, errorMessage, successMessage];

  VolunteerDashboardLoaded copyWith({
    List<HelpRequestModel>? requests,
    double? averageRating,
    int? totalRatings,
    String? errorMessage,
    String? successMessage,
    bool clearError = false,
    bool clearSuccess = false,
  }) {
    return VolunteerDashboardLoaded(
      requests: requests ?? this.requests,
      averageRating: averageRating ?? this.averageRating,
      totalRatings: totalRatings ?? this.totalRatings,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage: clearSuccess ? null : (successMessage ?? this.successMessage),
    );
  }
}

class VolunteerDashboardEmpty extends VolunteerDashboardState {
  final double? averageRating;
  final int totalRatings;

  const VolunteerDashboardEmpty({
    this.averageRating,
    this.totalRatings = 0,
    super.errorMessage,
    super.successMessage,
  });

  @override
  List<Object?> get props => [averageRating, totalRatings, errorMessage, successMessage];

  VolunteerDashboardEmpty copyWith({
    double? averageRating,
    int? totalRatings,
    String? errorMessage,
    String? successMessage,
    bool clearError = false,
    bool clearSuccess = false,
  }) {
    return VolunteerDashboardEmpty(
      averageRating: averageRating ?? this.averageRating,
      totalRatings: totalRatings ?? this.totalRatings,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage: clearSuccess ? null : (successMessage ?? this.successMessage),
    );
  }
}

class VolunteerDashboardError extends VolunteerDashboardState {
  const VolunteerDashboardError({required String errorMessage})
      : super(errorMessage: errorMessage);
}
