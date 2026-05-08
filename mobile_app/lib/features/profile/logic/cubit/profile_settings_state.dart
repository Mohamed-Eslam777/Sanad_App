import 'package:equatable/equatable.dart';

/// Status of an in-flight profile operation.
enum ProfileSettingsStatus {
  /// No operation in progress — form is idle.
  initial,

  /// An update or delete is in progress.
  loading,

  /// The last operation completed successfully.
  success,

  /// The last operation failed.
  failure,

  /// The user's account was deleted — navigate to login.
  accountDeleted,
}

/// Immutable state for [ProfileSettingsCubit].
class ProfileSettingsState extends Equatable {
  final ProfileSettingsStatus status;

  /// Human-readable error key (e.g. 'connection_error', 'profile_update_failed').
  /// Null when status is not [ProfileSettingsStatus.failure].
  final String? errorMessage;

  const ProfileSettingsState({
    this.status = ProfileSettingsStatus.initial,
    this.errorMessage,
  });

  ProfileSettingsState copyWith({
    ProfileSettingsStatus? status,
    String? errorMessage,
  }) {
    return ProfileSettingsState(
      status: status ?? this.status,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, errorMessage];
}
