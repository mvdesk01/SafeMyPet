import 'package:uuid/uuid.dart';

class AIChatMessage {
  final String id;
  final String message;
  final bool isUser;
  final DateTime createdAt;

  AIChatMessage({
    String? id,
    required this.message,
    required this.isUser,
    DateTime? createdAt,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now();
}