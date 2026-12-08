enum SupportIssueStatus {
  open('open', 'Open'),
  inProgress('inProgress', 'In Progress'),
  resolved('resolved', 'Resolved'),
  closed('closed', 'Closed');

  final String wireValue;
  final String label;
  const SupportIssueStatus(this.wireValue, this.label);

  static SupportIssueStatus fromWire(String? raw) {
    return SupportIssueStatus.values.firstWhere(
      (s) => s.wireValue == raw || s.name == raw,
      orElse: () => SupportIssueStatus.open,
    );
  }
}

class SupportIssueModel {
  final String id;
  final String societyId;
  final String userId;
  final String userName;
  final String flatNumber;
  final String category;
  final String subject;
  final String description;
  final String priority;
  final SupportIssueStatus status;
  final String? resolutionNote;
  final String? resolvedById;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? resolvedAt;

  const SupportIssueModel({
    required this.id,
    required this.societyId,
    required this.userId,
    required this.userName,
    required this.flatNumber,
    required this.category,
    required this.subject,
    required this.description,
    required this.priority,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.resolutionNote,
    this.resolvedById,
    this.resolvedAt,
  });

  SupportIssueModel copyWith({
    SupportIssueStatus? status,
    String? resolutionNote,
    String? resolvedById,
    DateTime? updatedAt,
    DateTime? resolvedAt,
  }) {
    return SupportIssueModel(
      id: id,
      societyId: societyId,
      userId: userId,
      userName: userName,
      flatNumber: flatNumber,
      category: category,
      subject: subject,
      description: description,
      priority: priority,
      status: status ?? this.status,
      resolutionNote: resolutionNote ?? this.resolutionNote,
      resolvedById: resolvedById ?? this.resolvedById,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      resolvedAt: resolvedAt ?? this.resolvedAt,
    );
  }
}

class VoiceMessageModel {
  final String id;
  final String societyId;
  final String senderId;
  final String senderName;
  final String senderRole;
  final String flatNumber;
  final String roomId;
  final String recipientScope;
  final String title;
  final String transcript;
  final String? audioBase64;
  final String? audioUrl;
  final String mimeType;
  final int durationSeconds;
  final DateTime createdAt;

  const VoiceMessageModel({
    required this.id,
    required this.societyId,
    required this.senderId,
    required this.senderName,
    required this.senderRole,
    required this.flatNumber,
    required this.roomId,
    required this.recipientScope,
    required this.title,
    required this.transcript,
    required this.mimeType,
    required this.durationSeconds,
    required this.createdAt,
    this.audioBase64,
    this.audioUrl,
  });
}
