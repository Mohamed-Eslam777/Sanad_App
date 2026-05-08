import 'package:equatable/equatable.dart';

/// Status of the public-profile data fetch.
enum PublicProfileStatus {
  /// Initial state — data has not been requested yet.
  initial,

  /// Fetching profile data from the server.
  loading,

  /// Profile data loaded successfully.
  loaded,

  /// An error occurred while fetching the profile.
  failure,

  /// The user is banned (server returned 403 with ban detail).
  banned,
}

/// Immutable state for [PublicProfileCubit].
class PublicProfileState extends Equatable {
  final PublicProfileStatus status;

  /// The decoded profile JSON map. Null until [status] == [loaded].
  final Map<String, dynamic>? profileData;

  /// Error key for UI to translate. Null when not in [failure] status.
  final String? errorMessage;

  const PublicProfileState({
    this.status = PublicProfileStatus.initial,
    this.profileData,
    this.errorMessage,
  });

  PublicProfileState copyWith({
    PublicProfileStatus? status,
    Map<String, dynamic>? profileData,
    String? errorMessage,
  }) {
    return PublicProfileState(
      status: status ?? this.status,
      profileData: profileData ?? this.profileData,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, profileData, errorMessage];
}
