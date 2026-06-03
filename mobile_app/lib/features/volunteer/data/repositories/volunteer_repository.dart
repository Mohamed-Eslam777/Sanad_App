import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:mobile_app/core/config/api_constants.dart';
import 'package:mobile_app/core/services/api_service.dart';
import 'package:mobile_app/shared/models/help_request_model.dart';
import 'package:mobile_app/features/volunteer/data/datasources/volunteer_local_data_source.dart';
import 'package:shared_preferences/shared_preferences.dart';

class VolunteerRatingData {
  final double? averageRating;
  final int totalRatings;

  VolunteerRatingData({this.averageRating, this.totalRatings = 0});
}

class VolunteerResult<T> {
  final T? data;
  final String? errorMessage;

  const VolunteerResult._({this.data, this.errorMessage});

  factory VolunteerResult.success([T? data]) => VolunteerResult._(data: data);
  factory VolunteerResult.failure(String message) =>
      VolunteerResult._(errorMessage: message);

  bool get isSuccess => errorMessage == null;
}

/// Single source of truth for all volunteer-related network operations.
class VolunteerRepository {
  final ApiClient _apiClient;
  final VolunteerLocalDataSource localDataSource;

  VolunteerRepository({
    ApiClient? apiClient,
    VolunteerLocalDataSource? localDataSource,
  })  : _apiClient = apiClient ?? ApiClient(),
        localDataSource = localDataSource ?? VolunteerLocalDataSource();
  /// Fetches the volunteer's rating.
  Future<VolunteerResult<VolunteerRatingData>> getVolunteerRating(int userId) async {
    try {
      final response = await _apiClient.get(
        Uri.parse(ApiConstants.volunteerRatingsUrl),
      );

      if (response.statusCode == 200) {
        var data = json.decode(utf8.decode(response.bodyBytes));
        return VolunteerResult.success(VolunteerRatingData(
          averageRating: data['average_rating']?.toDouble(),
          totalRatings: data['total_ratings'] ?? 0,
        ));
      }
      return VolunteerResult.failure('Failed to fetch ratings');
    } catch (e) {
      return VolunteerResult.failure('Connection error: $e');
    }
  }

  /// Fetches both active requests and the user's accepted requests, merging them.
  Future<VolunteerResult<List<HelpRequestModel>>> getActiveAndAcceptedRequests(int userId) async {
    try {
      var activeResponse = await _apiClient.get(Uri.parse(ApiConstants.activeRequestsUrl));
      var myAcceptedResponse = await _apiClient.get(
        Uri.parse(ApiConstants.myAcceptedRequestsUrl),
      );

      List<HelpRequestModel> allRequests = [];

      if (activeResponse.statusCode == 200) {
        List<dynamic> activeData = json.decode(utf8.decode(activeResponse.bodyBytes));
        allRequests.addAll(activeData.map((j) => HelpRequestModel.fromJson(j)).toList());
      }

      if (myAcceptedResponse.statusCode == 200) {
        List<dynamic> acceptedData = json.decode(utf8.decode(myAcceptedResponse.bodyBytes));
        var acceptedRequests = acceptedData.map((j) => HelpRequestModel.fromJson(j)).toList();

        for (var req in acceptedRequests) {
          if (!allRequests.any((r) => r.id == req.id)) {
            allRequests.add(req);
          }
        }
      }

      if (activeResponse.statusCode != 200 && myAcceptedResponse.statusCode != 200) {
         return VolunteerResult.failure('Failed to fetch requests');
      }

      await localDataSource.cacheActiveRequests(allRequests);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('volunteer_cache_time', DateTime.now().millisecondsSinceEpoch);

      return VolunteerResult.success(allRequests);
    } catch (e) {
      try {
        final prefs = await SharedPreferences.getInstance();
        final cacheTime = prefs.getInt('volunteer_cache_time') ?? 0;
        final now = DateTime.now().millisecondsSinceEpoch;
        
        // 3600000 ms = 1 hour
        if (now - cacheTime > 3600000) {
          // Cache expired
          return VolunteerResult.failure('Connection error: $e');
        }

        final cachedRequests = await localDataSource.getCachedActiveRequests();
        if (cachedRequests.isNotEmpty) {
          return VolunteerResult.success(cachedRequests);
        }
      } catch (_) {}
      return VolunteerResult.failure('Connection error: $e');
    }
  }

  /// Fetches only active requests (used by the map).
  Future<VolunteerResult<List<HelpRequestModel>>> getActiveRequests() async {
    try {
      final response = await _apiClient
          .get(Uri.parse(ApiConstants.activeRequestsUrl))
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(utf8.decode(response.bodyBytes));
        final requests = data.map((j) => HelpRequestModel.fromJson(j)).toList();
        
        await localDataSource.cacheActiveRequests(requests);
        
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt('volunteer_cache_time', DateTime.now().millisecondsSinceEpoch);

        return VolunteerResult.success(requests);
      } else {
        return VolunteerResult.failure('Failed to fetch requests (${response.statusCode})');
      }
    } catch (e) {
      try {
        final prefs = await SharedPreferences.getInstance();
        final cacheTime = prefs.getInt('volunteer_cache_time') ?? 0;
        final now = DateTime.now().millisecondsSinceEpoch;
        
        // 3600000 ms = 1 hour
        if (now - cacheTime > 3600000) {
          // Cache expired
          return VolunteerResult.failure('Connection error: $e');
        }

        final cachedRequests = await localDataSource.getCachedActiveRequests();
        if (cachedRequests.isNotEmpty) {
          return VolunteerResult.success(cachedRequests);
        }
      } catch (_) {}
      return VolunteerResult.failure('Connection error: $e');
    }
  }

  /// Accepts a help request.
  Future<VolunteerResult<void>> acceptRequest(int requestId, int volunteerId) async {
    try {
      var uri = Uri.parse(ApiConstants.acceptRequestUrl(requestId));
      var request = http.MultipartRequest("POST", uri);

      var response = await _apiClient.send(request);

      if (response.statusCode == 200) {
        return VolunteerResult.success();
      } else {
        var responseBody = await response.stream.bytesToString();
        var errorMsg = 'Failed to accept request';
        try {
            var decoded = json.decode(responseBody);
            if (decoded['detail'] != null) {
              errorMsg = decoded['detail'];
            }
        } catch(_) {}
        return VolunteerResult.failure(errorMsg);
      }
    } catch (e) {
      return VolunteerResult.failure('Connection error: $e');
    }
  }
}
