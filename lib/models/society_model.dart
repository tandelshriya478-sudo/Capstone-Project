class SocietyModel {
  final String id;
  final String name;
  final String? address;
  final int? buildingCount;
  final List<String> wings;
  final String committeeInviteCode;
  final String createdByUserId;
  final DateTime createdAt;

  const SocietyModel({
    required this.id,
    required this.name,
    this.address,
    this.buildingCount,
    this.wings = const [],
    required this.committeeInviteCode,
    required this.createdByUserId,
    required this.createdAt,
  });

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
    String? committeeInviteCode,
  }) {
    return SocietyModel(
      id: id,
      name: name,
      address: address,
      buildingCount: buildingCount,
      wings: wings,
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
        'committeeInviteCode': committeeInviteCode,
        'createdByUserId': createdByUserId,
        'createdAt': createdAt.toIso8601String(),
      };

  factory SocietyModel.fromJson(Map<String, dynamic> json) => SocietyModel(
        id: json['id'] as String,
        name: json['name'] as String,
        address: json['address'] as String?,
        buildingCount: json['buildingCount'] as int?,
        wings: (json['wings'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
        committeeInviteCode:
            (json['committeeInviteCode'] as String?) ?? '',
        createdByUserId: json['createdByUserId'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}
