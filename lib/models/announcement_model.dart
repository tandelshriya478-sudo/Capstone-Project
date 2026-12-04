class AnnouncementModel {
  final String id;
  final String title;
  final String message;
  final String category;
  final String authorName;
  final DateTime createdAt;
  final bool isPinned;
  final String audience;

  const AnnouncementModel({
    required this.id,
    required this.title,
    required this.message,
    required this.category,
    required this.authorName,
    required this.createdAt,
    this.isPinned = false,
    this.audience = 'All Residents',
  });

  AnnouncementModel copyWith({
    String? id,
    String? title,
    String? message,
    String? category,
    String? authorName,
    DateTime? createdAt,
    bool? isPinned,
    String? audience,
  }) {
    return AnnouncementModel(
      id: id ?? this.id,
      title: title ?? this.title,
      message: message ?? this.message,
      category: category ?? this.category,
      authorName: authorName ?? this.authorName,
      createdAt: createdAt ?? this.createdAt,
      isPinned: isPinned ?? this.isPinned,
      audience: audience ?? this.audience,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'message': message,
        'category': category,
        'authorName': authorName,
        'createdAt': createdAt.toIso8601String(),
        'isPinned': isPinned,
        'audience': audience,
      };
}
