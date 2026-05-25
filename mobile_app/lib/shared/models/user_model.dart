class UserModel {
  final int id;
  final String name;
  final String email;
  final String role;
  final String phone;
  final String age;
  final String gender;
  final String? disabilityType;
  final String? idCardPath;
  final String? selfiePath;
  final bool isActive;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.phone,
    required this.age,
    required this.gender,
    this.disabilityType,
    this.idCardPath,
    this.selfiePath,
    required this.isActive,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['user_id'] ?? json['id'] ?? 0,
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      role: json['role'] ?? '',
      phone: json['phone'] ?? '',
      age: json['age'] ?? '',
      gender: json['gender'] ?? '',
      disabilityType: json['disability_type'],
      idCardPath: json['id_card_path'],
      selfiePath: json['selfie_path'],
      isActive: json['is_active'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'role': role,
      'phone': phone,
      'age': age,
      'gender': gender,
      'disability_type': disabilityType,
      'id_card_path': idCardPath,
      'selfie_path': selfiePath,
      'is_active': isActive,
    };
  }
}