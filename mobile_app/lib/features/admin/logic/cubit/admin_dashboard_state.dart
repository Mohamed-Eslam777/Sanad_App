import 'package:equatable/equatable.dart';

enum AdminDashboardStatus { initial, loading, loaded, error }

class AdminDashboardState extends Equatable {
  final AdminDashboardStatus status;
  final List<dynamic> volunteers;
  final List<dynamic> individuals;
  final Map<String, dynamic>? statistics;
  final String? errorMessage;
  final String? successMessage;

  const AdminDashboardState({
    this.status = AdminDashboardStatus.initial,
    this.volunteers = const [],
    this.individuals = const [],
    this.statistics,
    this.errorMessage,
    this.successMessage,
  });

  AdminDashboardState copyWith({
    AdminDashboardStatus? status,
    List<dynamic>? volunteers,
    List<dynamic>? individuals,
    Map<String, dynamic>? statistics,
    String? errorMessage,
    String? successMessage,
    bool clearError = false,
    bool clearSuccess = false,
  }) {
    return AdminDashboardState(
      status: status ?? this.status,
      volunteers: volunteers ?? this.volunteers,
      individuals: individuals ?? this.individuals,
      statistics: statistics ?? this.statistics,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage: clearSuccess ? null : (successMessage ?? this.successMessage),
    );
  }

  @override
  List<Object?> get props => [
        status,
        volunteers,
        individuals,
        statistics,
        errorMessage,
        successMessage,
      ];
}
