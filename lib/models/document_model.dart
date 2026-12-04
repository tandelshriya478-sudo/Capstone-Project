import '../../core/constants/app_constants.dart';

class SocietyDocumentModel {
  final String id;
  final String title;
  final DocumentType type;
  final String summary;
  final String content;
  final String fileName;
  final String fileSize;
  final String uploadedBy;
  final DateTime uploadedAt;
  final List<String> tags;

  const SocietyDocumentModel({
    required this.id,
    required this.title,
    required this.type,
    required this.summary,
    required this.content,
    required this.fileName,
    required this.fileSize,
    required this.uploadedBy,
    required this.uploadedAt,
    this.tags = const [],
  });

  SocietyDocumentModel copyWith({
    String? id,
    String? title,
    DocumentType? type,
    String? summary,
    String? content,
    String? fileName,
    String? fileSize,
    String? uploadedBy,
    DateTime? uploadedAt,
    List<String>? tags,
  }) {
    return SocietyDocumentModel(
      id: id ?? this.id,
      title: title ?? this.title,
      type: type ?? this.type,
      summary: summary ?? this.summary,
      content: content ?? this.content,
      fileName: fileName ?? this.fileName,
      fileSize: fileSize ?? this.fileSize,
      uploadedBy: uploadedBy ?? this.uploadedBy,
      uploadedAt: uploadedAt ?? this.uploadedAt,
      tags: tags ?? this.tags,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'type': type.name,
        'summary': summary,
        'content': content,
        'fileName': fileName,
        'fileSize': fileSize,
        'uploadedBy': uploadedBy,
        'uploadedAt': uploadedAt.toIso8601String(),
        'tags': tags,
      };
}
