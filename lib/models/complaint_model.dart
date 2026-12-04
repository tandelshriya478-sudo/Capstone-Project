import '../../core/constants/app_constants.dart';

class ComplaintModel {
  final String id;
  final String title;
  final String description;
  final ComplaintCategory category;
  final ComplaintPriority priority;
  final ComplaintStatus status;
  final String flatNumber;
  final String residentName;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? assignedTo;
  final String? committeeRemark;

  const ComplaintModel({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.priority,
    required this.status,
    required this.flatNumber,
    required this.residentName,
    required this.createdAt,
    required this.updatedAt,
    this.assignedTo,
    this.committeeRemark,
  });

  ComplaintModel copyWith({
    ComplaintCategory? category,
    ComplaintPriority? priority,
    ComplaintStatus? status,
    DateTime? updatedAt,
    String? assignedTo,
    String? committeeRemark,
  }) {
    return ComplaintModel(
      id: id,
      title: title,
      description: description,
      category: category ?? this.category,
      priority: priority ?? this.priority,
      status: status ?? this.status,
      flatNumber: flatNumber,
      residentName: residentName,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      assignedTo: assignedTo ?? this.assignedTo,
      committeeRemark: committeeRemark ?? this.committeeRemark,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'category': category.name,
        'priority': priority.name,
        'status': status.name,
        'flatNumber': flatNumber,
        'residentName': residentName,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'assignedTo': assignedTo,
        'committeeRemark': committeeRemark,
      };
}
