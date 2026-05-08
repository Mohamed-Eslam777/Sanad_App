import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:mobile_app/features/profile/data/repositories/profile_repository.dart';
import 'package:mobile_app/features/profile/logic/cubit/public_profile_state.dart';

/// Manages the public profile screen's data lifecycle.
///
/// Responsibilities:
///  • Fetch profile on creation.
///  • Handle review deletion (admin-only).
///  • Track expanded/collapsed review cards.
class PublicProfileCubit extends Cubit<PublicProfileState> {
  final ProfileRepository _repository;
  final int userId;

  /// IDs of reviews whose comment text is fully expanded.
  final Set<int> expandedReviewIds = {};

  PublicProfileCubit({
    required ProfileRepository repository,
    required this.userId,
  })  : _repository = repository,
        super(const PublicProfileState()) {
    fetchProfile();
  }

  // ── Fetch Profile ─────────────────────────────────────────────────────

  /// Fetches (or refreshes) the public profile for [userId].
  Future<void> fetchProfile() async {
    emit(state.copyWith(status: PublicProfileStatus.loading));

    final result = await _repository.fetchPublicProfile(userId: userId);

    if (result.isBanned) {
      emit(state.copyWith(status: PublicProfileStatus.banned));
      return;
    }

    if (result.isSuccess) {
      emit(state.copyWith(
        status: PublicProfileStatus.loaded,
        profileData: result.data,
      ));
    } else {
      emit(state.copyWith(
        status: PublicProfileStatus.failure,
        errorMessage: result.errorMessage,
      ));
    }
  }

  // ── Delete Review ─────────────────────────────────────────────────────

  /// Deletes a review then refreshes the profile data.
  Future<void> deleteReview({required int reviewId}) async {
    final result = await _repository.deleteReview(reviewId: reviewId);

    if (result.isBanned) {
      emit(state.copyWith(status: PublicProfileStatus.banned));
      return;
    }

    if (result.isSuccess) {
      // Re-fetch to get updated reviews + stats.
      await fetchProfile();
    } else {
      emit(state.copyWith(
        status: PublicProfileStatus.failure,
        errorMessage: result.errorMessage,
      ));
    }
  }

  // ── Review Expand/Collapse ────────────────────────────────────────────

  /// Toggles the expanded state for a review comment.
  void toggleReviewExpanded(int reviewId) {
    if (expandedReviewIds.contains(reviewId)) {
      expandedReviewIds.remove(reviewId);
    } else {
      expandedReviewIds.add(reviewId);
    }
    // Re-emit current state to trigger a rebuild.
    emit(state.copyWith(
      status: state.status,
      profileData: state.profileData,
    ));
  }
}
