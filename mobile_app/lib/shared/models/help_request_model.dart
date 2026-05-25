import 'package:mobile_app/shared/models/user_model.dart';

class HelpRequestModel {
  final int id;
  final String requestType;
  final String description;
  final String location;
  final double? latitude;
  final double? longitude;
  final String status;
  final String createdAt;
  final IndividualInfo? individual;
  final VolunteerInfo? volunteer;

  HelpRequestModel({
    required this.id,
    required this.requestType,
    required this.description,
    required this.location,
    this.latitude,
    this.longitude,
    required this.status,
    required this.createdAt,
    this.individual,
    this.volunteer,
  });

  bool get hasCoordinates => latitude != null && longitude != null;

  factory HelpRequestModel.fromJson(Map<String, dynamic> json) {
    return HelpRequestModel(
      id: json['id'] ?? 0,
      requestType: json['request_type'] ?? '',
      description: json['description'] ?? '',
      location: json['location'] ?? '',
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      status: json['status'] ?? 'pending',
      createdAt: json['created_at'] ?? '',
      individual: json['individual'] != null
          ? IndividualInfo.fromJson(json['individual'])
          : null,
      volunteer: json['volunteer'] != null
          ? VolunteerInfo.fromJson(json['volunteer'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'request_type': requestType,
      'description': description,
      'location': location,
      'latitude': latitude,
      'longitude': longitude,
      'status': status,
      'created_at': createdAt,
      'individual': individual?.toJson(),
      'volunteer': volunteer?.toJson(),
    };
  }
}

class IndividualInfo {
  final int id;
  final String name;
  final String phone;
  final String? selfiePath;
  final String? disabilityType;

  IndividualInfo({
    required this.id,
    required this.name,
    required this.phone,
    this.selfiePath,
    this.disabilityType,
  });

  factory IndividualInfo.fromJson(Map<String, dynamic> json) {
    return IndividualInfo(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      phone: json['phone'] ?? '',
      selfiePath: json['selfie_path'],
      disabilityType: json['disability_type'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'selfie_path': selfiePath,
      'disability_type': disabilityType,
    };
  }
  
  // Convert to UserModel for chat
  UserModel toUserModel() {
    return UserModel(
      id: id,
      name: name,
      phone: phone,
      email: '',
      age: '',
      gender: '',
      isActive: true,
      role: 'needy',
      selfiePath: selfiePath,
    );
  }
}

class VolunteerInfo {
  final int id;
  final String name;
  final String phone;
  final String? selfiePath;

  VolunteerInfo({
    required this.id,
    required this.name,
    required this.phone,
    this.selfiePath,
  });

  factory VolunteerInfo.fromJson(Map<String, dynamic> json) {
    return VolunteerInfo(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      phone: json['phone'] ?? '',
      selfiePath: json['selfie_path'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'selfie_path': selfiePath,
    };
  }
  
  // Convert to UserModel for chat
  UserModel toUserModel() {
    return UserModel(
      id: id,
      name: name,
      phone: phone,
      email: '',
      age: '',
      gender: '',
      isActive: true,
      role: 'volunteer',
      selfiePath: selfiePath,
    );
  }
}