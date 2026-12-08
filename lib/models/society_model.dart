class SocietyModel {
  final String id;
  final String name;
  final String? address;
  final int? buildingCount;
  final List<String> wings;
  final String buildingAdminId;
  final String committeeInviteCode;
  final String createdByUserId;
  final DateTime createdAt;

  const SocietyModel({
    required this.id,
    required this.name,
    this.address,
    this.buildingCount,
    this.wings = const [],
    String? buildingAdminId,
    this.committeeInviteCode = '',
    required this.createdByUserId,
    required this.createdAt,
  }) : buildingAdminId = buildingAdminId ?? createdByUserId;

  static List<String> generateWings(int? count) {
    if (count == null || count <= 0) return const [];
    return List<String>.generate(count, (index) {
      if (index < 26) {
        return 'Wing ${String.fromCharCode(65 + index)}';
      }
      return 'Wing ${index + 1}';
    });
  }

  SocietyModel copyWith({
    String? buildingAdminId,
    String? committeeInviteCode,
  }) {
    return SocietyModel(
      id: id,
      name: name,
      address: address,
      buildingCount: buildingCount,
      wings: wings,
      buildingAdminId: buildingAdminId ?? this.buildingAdminId,
      committeeInviteCode: committeeInviteCode ?? this.committeeInviteCode,
      createdByUserId: createdByUserId,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'address': address,
        'buildingCount': buildingCount,
        'wings': wings,
        'buildingAdminId': buildingAdminId,
        'committeeInviteCode': committeeInviteCode,
        'createdByUserId': createdByUserId,
        'createdAt': createdAt.toIso8601String(),
      };

  factory SocietyModel.fromJson(Map<String, dynamic> json) {
    final creator = (json['createdByUserId'] as String?) ?? '';
    return SocietyModel(
      id: json['id'] as String,
      name: json['name'] as String,
      address: json['address'] as String?,
      buildingCount: json['buildingCount'] as int?,
      wings: (json['wings'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      buildingAdminId: (json['buildingAdminId'] as String?) ?? creator,
      committeeInviteCode: (json['committeeInviteCode'] as String?) ?? '',
      createdByUserId: creator,
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}