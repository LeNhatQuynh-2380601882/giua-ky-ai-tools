import 'dart:typed_data';

/// Role of a participant in an AI conversation.
enum AiRole {
  user,
  model,
}

/// Binary attachment (e.g. image bytes) sent alongside a text prompt.
class AiAttachment {
  const AiAttachment({
    required this.mimeType,
    required this.bytes,
  });

  final String mimeType;
  final Uint8List bytes;
}

/// Backend-agnostic chat message model.
class AiMessage {
  const AiMessage({
    required this.role,
    required this.text,
    this.attachments = const [],
    this.createdAt,
  });

  final AiRole role;
  final String text;
  final List<AiAttachment> attachments;
  final DateTime? createdAt;

  bool get isUser => role == AiRole.user;
}
