// This enum defines who sent the message
// In production apps, you might have: user, ai, system, admin
enum MessageSender {
  user,
  ai,
}

// This is our data model - think of it as a blueprint for every message
// In real apps like WhatsApp, this would have 20+ fields
class Message {
  final String id;
  final String content;
  final MessageSender sender;
  final DateTime timestamp;
  final bool isError;

  Message({
    required this.id,
    required this.content,
    required this.sender,
    required this.timestamp,
    this.isError = false,
  });

  // Factory constructor - a Dart pattern used by Google's own code
  // This creates a Message from JSON (useful for API responses)
  factory Message.fromJson(Map<String, dynamic> json) {
    return Message(
      id: json['id'] ?? DateTime.now().millisecondsSinceEpoch.toString(),
      content: json['content'] ?? '',
      sender: json['sender'] == 'user' ? MessageSender.user : MessageSender.ai,
      timestamp: DateTime.parse(json['timestamp'] ?? DateTime.now().toIso8601String()),
      isError: json['isError'] ?? false,
    );
  }

  // Convert Message to JSON - essential for saving chat history
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'content': content,
      'sender': sender == MessageSender.user ? 'user' : 'ai',
      'timestamp': timestamp.toIso8601String(),
      'isError': isError,
    };
  }
}