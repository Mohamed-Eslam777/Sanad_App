class UserModel {
  final int id;
  final String name;
  final String role;
  final String phone;
  final String? selfiePath;

  UserModel({
    required this.id,
    required this.name,
    required this.role,
    required this.phone,
    this.selfiePath,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['user_id'] ?? json['id'] ?? 0,
      name: json['name'] ?? '',
      role: json['role'] ?? '',
      phone: json['phone'] ?? '',
      selfiePath: json['selfie_path'],
    );
  }
}