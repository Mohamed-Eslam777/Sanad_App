import 'package:equatable/equatable.dart';

enum AdminUserDetailsStatus { initial, loading, loaded, error }

class AdminUserDetailsState extends Equatable {
  final AdminUserDetailsStatus status;
  final Map<String, dynamic>? userDetails;
  final String? errorMessage;
  final String? successMessage;

  const AdminUserDetailsState({
    this.status = AdminUserDetailsStatus.initial,
    this.userDetails,
    this.errorMessage,
    this.successMessage,
  });

  AdminUserDetailsState copyWith({
    AdminUserDetailsStatus? status,
    Map<String, dynamic>? userDetails,
    String? errorMessage,
    String? successMessage,
    bool clearError = false,
    bool clearSuccess = false,
  }) {
    return AdminUserDetailsState(
      status: status ?? this.status,
      userDetails: userDetails ?? this.userDetails,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage: clearSuccess ? null : (successMessage ?? this.successMessage),
    );
  }

  @override
  List<Object?> get props => [status, userDetails, errorMessage, successMessage];
}
