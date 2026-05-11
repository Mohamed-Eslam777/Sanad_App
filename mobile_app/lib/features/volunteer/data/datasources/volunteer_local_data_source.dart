import 'dart:convert';
import 'package:mobile_app/core/services/local_storage_service.dart';
import 'package:mobile_app/shared/models/help_request_model.dart';

class VolunteerLocalDataSource {
  static const String _boxName = 'volunteer_requests_box';
  static const String _activeRequestsKey = 'active_requests';

  Future<void> cacheActiveRequests(List<HelpRequestModel> requests) async {
    final box = await LocalStorageService.openBox<String>(_boxName);
    final jsonList = requests.map((e) => e.toJson()).toList();
    await box.put(_activeRequestsKey, json.encode(jsonList));
  }

  Future<List<HelpRequestModel>> getCachedActiveRequests() async {
    final box = await LocalStorageService.openBox<String>(_boxName);
    final String? jsonString = box.get(_activeRequestsKey);
    if (jsonString != null) {
      final List<dynamic> jsonList = json.decode(jsonString);
      return jsonList.map((j) => HelpRequestModel.fromJson(j as Map<String, dynamic>)).toList();
    }
    return [];
  }
}
