import '../../core/constants/app_constants.dart';

class UserModel {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String flatNumber;
  final String wing;
  final UserRole role;
  final String? designation;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.flatNumber,
    required this.wing,
    required this.role,
    this.designation,
  });

  UserModel copyWith({
    String? id,
    String? name,
    String? email,
    String? phone,
    String? flatNumber,
    String? wing,
    UserRole? role,
    String? designation,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      flatNumber: flatNumber ?? this.flatNumber,
      wing: wing ?? this.wing,
      role: role ?? this.role,
      designation: designation ?? this.designation,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'phone': phone,
        'flatNumber': flatNumber,
        'wing': wing,
        'role': role.name,
        'designation': designation,
      };

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
        id: json['id'] as String,
        name: json['name'] as String,
        email: json['email'] as String,
        phone: json['phone'] as String,
        flatNumber: json['flatNumber'] as String,
        wing: json['wing'] as String,
        role: UserRole.values.firstWhere(
          (r) => r.name == json['role'],
          orElse: () => UserRole.resident,
        ),
        designation: json['designation'] as String?,
      );
}
