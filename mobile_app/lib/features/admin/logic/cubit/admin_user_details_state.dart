import 'package:equatable/equatable.dart';

enum AdminUserDetailsStatus { initial, loading, loaded, error }

class AdminUserDetailsState extends Equatable {
  final AdminUserDetailsStatus status;
  final Map<String, dynamic>? userDetails;
  final String? errorMessage;

  const AdminUserDetailsState({
    this.status = AdminUserDetailsStatus.initial,
    this.userDetails,
    this.errorMessage,
  });

  AdminUserDetailsState copyWith({
    AdminUserDetailsStatus? status,
    Map<String, dynamic>? userDetails,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AdminUserDetailsState(
      status: status ?? this.status,
      userDetails: userDetails ?? this.userDetails,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [status, userDetails, errorMessage];
}
