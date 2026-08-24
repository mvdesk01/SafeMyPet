class AIConversationMessage {
  final String role;
  final String content;

  AIConversationMessage({
    required this.role,
    required this.content,
  });

  Map<String, dynamic> toJson() {
    return {
      "role": role,
      "content": content,
    };
  }
}