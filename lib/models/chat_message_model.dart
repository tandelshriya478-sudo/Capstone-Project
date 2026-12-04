class ChatMessageModel {
  final String id;
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final String? suggestedActionLabel;
  final String? suggestedRouteKey;

  const ChatMessageModel({
    required this.id,
    required this.text,
    required this.isUser,
    required this.timestamp,
    this.suggestedActionLabel,
    this.suggestedRouteKey,
  });
}
