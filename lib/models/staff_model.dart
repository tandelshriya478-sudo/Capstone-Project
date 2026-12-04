import '../../core/constants/app_constants.dart';

class StaffMemberModel {
  final String id;
  final String name;
  final StaffRole role;
  final String shift;
  final String gateOrZone;
  final String phone;
  final bool isOnDuty;
  final String employeeCode;
  final DateTime joinedDate;

  const StaffMemberModel({
    required this.id,
    required this.name,
    required this.role,
    required this.shift,
    required this.gateOrZone,
    required this.phone,
    this.isOnDuty = true,
    required this.employeeCode,
    required this.joinedDate,
  });

  StaffMemberModel copyWith({
    String? name,
    StaffRole? role,
    String? shift,
    String? gateOrZone,
    String? phone,
    bool? isOnDuty,
  }) {
    return StaffMemberModel(
      id: id,
      name: name ?? this.name,
      role: role ?? this.role,
      shift: shift ?? this.shift,
      gateOrZone: gateOrZone ?? this.gateOrZone,
      phone: phone ?? this.phone,
      isOnDuty: isOnDuty ?? this.isOnDuty,
      employeeCode: employeeCode,
      joinedDate: joinedDate,
    );
  }
}
