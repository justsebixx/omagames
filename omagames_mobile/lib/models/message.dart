class Message {
  final String id;
  final String senderId;
  final String senderName;
  final String receiverId;
  final String receiverName;
  final String message;
  final bool isRead;
  final DateTime createdAt;

  Message({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.receiverId,
    required this.receiverName,
    required this.message,
    this.isRead = false,
    required this.createdAt,
  });

  factory Message.fromJson(Map<String, dynamic> json) {
    return Message(
      id: json['_id'].toString(),
      senderId: json['senderId'].toString(),
      senderName: json['senderName'] ?? 'Utilisateur',
      receiverId: json['receiverId'].toString(),
      receiverName: json['receiverName'] ?? 'Utilisateur',
      message: json['message'].toString(),
      isRead: json['isRead'] ?? false,
      createdAt: DateTime.parse(json['createdAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'senderId': senderId,
      'senderName': senderName,
      'receiverId': receiverId,
      'receiverName': receiverName,
      'message': message,
    };
  }
}

class Conversation {
  final String otherUserId;
  final String otherUserName;
  final String lastMessage;
  final DateTime lastMessageDate;
  final int unreadCount;

  Conversation({
    required this.otherUserId,
    required this.otherUserName,
    required this.lastMessage,
    required this.lastMessageDate,
    this.unreadCount = 0,
  });

  factory Conversation.fromJson(Map<String, dynamic> json) {
    return Conversation(
      otherUserId: json['_id'].toString(),
      otherUserName: json['otherUserName'] ?? 'Utilisateur',
      lastMessage: json['lastMessage'] ?? '',
      lastMessageDate: DateTime.parse(json['lastMessageDate']),
      unreadCount: json['unreadCount'] ?? 0,
    );
  }
}
