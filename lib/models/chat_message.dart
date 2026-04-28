import 'package:uuid/uuid.dart';

enum MessageStatus { sending, sent, delivered, failed }

class ChatMessage {
  final String id;
  final String senderId;
  final String senderName;
  final String content;
  final DateTime timestamp;
  final bool isMe;
  MessageStatus status;

  ChatMessage({
    String? id,
    required this.senderId,
    required this.senderName,
    required this.content,
    required this.isMe,
    DateTime? timestamp,
    this.status = MessageStatus.sent,
  })  : id = id ?? const Uuid().v4(),
        timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toJson() => {
    'id': id,
    'senderId': senderId,
    'senderName': senderName,
    'content': content,
    'timestamp': timestamp.millisecondsSinceEpoch,
  };

  factory ChatMessage.fromJson(Map<String, dynamic> json, {required bool isMe}) =>
      ChatMessage(
        id: json['id'],
        senderId: json['senderId'],
        senderName: json['senderName'],
        content: json['content'],
        isMe: isMe,
        timestamp: DateTime.fromMillisecondsSinceEpoch(json['timestamp']),
        status: MessageStatus.delivered,
      );
}

class DiscoveredDevice {
  final String endpointId;
  final String endpointName;
  bool isConnected;
  bool isConnecting;
  DateTime? connectedAt;

  DiscoveredDevice({
    required this.endpointId,
    required this.endpointName,
    this.isConnected = false,
    this.isConnecting = false,
    this.connectedAt,
  });
}