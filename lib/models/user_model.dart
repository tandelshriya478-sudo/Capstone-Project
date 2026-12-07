
import '../../core/constants/app_constants.dart';

class UserModel {
  final String id;
  final String societyId;
  final String name;
  final String email;
  final String phone;
  final String flatNumber;
  final String wing;
  final UserRole role;
  final ApprovalStatus approvalStatus;
  final OwnershipStatus? ownershipStatus;
  final String? designation;
  final String? residentCode;
  final String? photoUrl;
  final DateTime? createdAt;
  final String? requestedPosition;
  final bool isSocietyAdmin;
  final bool canVerifyResidents;
  final bool canManageCommittee;

  const UserModel({
    required this.id,
    this.societyId = AppConstants.defaultSocietyId,
    required this.name,
    required this.email,
    required this.phone,
    required this.flatNumber,
    required this.wing,
    required this.role,
    this.approvalStatus = ApprovalStatus.approved,
    this.ownershipStatus,
    this.designation,
    this.residentCode,
    this.photoUrl,
    this.createdAt,
    this.requestedPosition,
    this.isSocietyAdmin = false,
    this.canVerifyResidents = false,
    this.canManageCommittee = false,
  });

  bool get isApproved => approvalStatus == ApprovalStatus.approved;
  bool get isPending => approvalStatus == ApprovalStatus.pending;
  bool get isRejected => approvalStatus == ApprovalStatus.rejected;
  bool get isCommitteeApplicant =>
      requestedPosition != null && role != UserRole.committee;

  UserModel copyWith({
    String? id,
    String? societyId,
    String? name,
    String? email,
    String? phone,
    String? flatNumber,
    String? wing,
    UserRole? role,
    ApprovalStatus? approvalStatus,
    OwnershipStatus? ownershipStatus,
    String? designation,
    String? residentCode,
    String? photoUrl,
    DateTime? createdAt,
    String? requestedPosition,
    bool clearRequestedPosition = false,
    bool? isSocietyAdmin,
    bool? canVerifyResidents,
    bool? canManageCommittee,
  }) {
    return UserModel(
      id: id ?? this.id,
      societyId: societyId ?? this.societyId,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      flatNumber: flatNumber ?? this.flatNumber,
      wing: wing ?? this.wing,
      role: role ?? this.role,
      approvalStatus: approvalStatus ?? this.approvalStatus,
      ownershipStatus: ownershipStatus ?? this.ownershipStatus,
      designation: designation ?? this.designation,
      residentCode: residentCode ?? this.residentCode,
      photoUrl: photoUrl ?? this.photoUrl,
      createdAt: createdAt ?? this.createdAt,
      requestedPosition: clearRequestedPosition
          ? null
          : (requestedPosition ?? this.requestedPosition),
      isSocietyAdmin: isSocietyAdmin ?? this.isSocietyAdmin,
      canVerifyResidents: canVerifyResidents ?? this.canVerifyResidents,
      canManageCommittee: canManageCommittee ?? this.canManageCommittee,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'societyId': societyId,
        'name': name,
        'email': email,
        'phone': phone,
        'flatNumber': flatNumber,
        'wing': wing,
        'role': role.name,
        'approvalStatus': approvalStatus.name,
        'ownershipStatus': ownershipStatus?.name,
        'designation': designation,
        'residentCode': residentCode,
        'photoUrl': photoUrl,
        if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
        'requestedPosition': requestedPosition,
        'isSocietyAdmin': isSocietyAdmin,
        'canVerifyResidents': canVerifyResidents,
        'canManageCommittee': canManageCommittee,
      };

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
        id: json['id'] as String,
        societyId:
            (json['societyId'] as String?) ?? AppConstants.defaultSocietyId,
        name: json['name'] as String,
        email: json['email'] as String,
        phone: json['phone'] as String,
        flatNumber: json['flatNumber'] as String,
        wing: json['wing'] as String,
        role: UserRole.values.firstWhere(
          (r) => r.name == json['role'],
          orElse: () => UserRole.resident,
        ),
        approvalStatus: ApprovalStatus.values.firstWhere(
          (s) => s.name == json['approvalStatus'],
          orElse: () => ApprovalStatus.approved,
        ),
        ownershipStatus: json['ownershipStatus'] == null
            ? null
            : OwnershipStatus.values.firstWhere(
                (o) => o.name == json['ownershipStatus'],
                orElse: () => OwnershipStatus.owner,
              ),
        designation: json['designation'] as String?,
        residentCode: json['residentCode'] as String?,
        photoUrl: json['photoUrl'] as String?,
        createdAt: json['createdAt'] == null
            ? null
            : DateTime.tryParse(json['createdAt'].toString()),
        requestedPosition: json['requestedPosition'] as String?,
        isSocietyAdmin: (json['isSocietyAdmin'] as bool?) ?? false,
        canVerifyResidents: (json['canVerifyResidents'] as bool?) ?? false,
        canManageCommittee: (json['canManageCommittee'] as bool?) ?? false,
      );
}
