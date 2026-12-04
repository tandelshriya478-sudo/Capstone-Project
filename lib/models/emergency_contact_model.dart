class EmergencyContactModel {
  final String id;
  final String title;
  final String subtitle;
  final String phone;
  final String category; // Public Emergency, Society Helpdesk, Medical, Utility
  final bool isAvailable24x7;

  const EmergencyContactModel({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.phone,
    required this.category,
    this.isAvailable24x7 = true,
  });
}
