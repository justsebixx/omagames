enum FriendStatus { pending, accepted, blocked }

class Friend {
  final String id; // userId de l'ami
  final int friendshipId; // ID de la relation d'amitié côté API
  final String username;
  final String? avatarUrl;
  final FriendStatus status;
  final bool isOnline;
  final bool
  isSender; // true si c'est l'utilisateur courant qui a envoyé la demande
  final DateTime addedAt;

  Friend({
    required this.id,
    this.friendshipId = 0,
    required this.username,
    this.avatarUrl,
    required this.status,
    this.isOnline = false,
    this.isSender = false,
    required this.addedAt,
  });

  /// Parse depuis la réponse Friendship de l'API
  /// currentUserId est utilisé pour déterminer qui est l'ami (requester ou receiver)
  factory Friend.fromFriendshipJson(
    Map<String, dynamic> json,
    String currentUserId, {
    String? friendUsername,
    String? friendAvatarUrl,
  }) {
    final requesterId = json['userIdRequester']?.toString() ?? '';
    final receiverId = json['userIdReceiver']?.toString() ?? '';

    // L'ami est l'autre personne dans la relation
    final friendId = (requesterId == currentUserId) ? receiverId : requesterId;
    final isSender = (requesterId == currentUserId);

    // Parser le statut
    final statusStr = (json['status']?.toString() ?? 'PENDING').toUpperCase();
    FriendStatus status;
    switch (statusStr) {
      case 'ACCEPTED':
        status = FriendStatus.accepted;
        break;
      case 'BLOCKED':
        status = FriendStatus.blocked;
        break;
      default:
        status = FriendStatus.pending;
    }

    return Friend(
      id: friendId,
      friendshipId: json['idFriendship'] ?? json['id'] ?? 0,
      username:
          friendUsername ?? json['friendUsername']?.toString() ?? 'Utilisateur',
      avatarUrl: friendAvatarUrl,
      status: status,
      isOnline: json['isOnline'] as bool? ?? false,
      isSender: isSender,
      addedAt: json['createdAt'] != null
          ? (DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now())
          : DateTime.now(),
    );
  }

  /// Parse générique depuis JSON
  factory Friend.fromJson(Map<String, dynamic> json) {
    final statusStr = (json['status']?.toString() ?? 'pending').toLowerCase();
    FriendStatus status;
    switch (statusStr) {
      case 'accepted':
        status = FriendStatus.accepted;
        break;
      case 'blocked':
        status = FriendStatus.blocked;
        break;
      default:
        status = FriendStatus.pending;
    }

    return Friend(
      id: json['id'].toString(),
      friendshipId: json['friendshipId'] ?? 0,
      username: json['username']?.toString() ?? '',
      avatarUrl:
          json['avatarUrl']?.toString() ?? json['avatar_url']?.toString(),
      status: status,
      isOnline:
          json['isOnline'] as bool? ?? json['is_online'] as bool? ?? false,
      isSender: json['isSender'] as bool? ?? false,
      addedAt:
          DateTime.tryParse(
            json['addedAt']?.toString() ?? json['added_at']?.toString() ?? '',
          ) ??
          DateTime.now(),
    );
  }

  Friend copyWith({
    String? id,
    int? friendshipId,
    String? username,
    String? avatarUrl,
    FriendStatus? status,
    bool? isOnline,
    bool? isSender,
    DateTime? addedAt,
  }) {
    return Friend(
      id: id ?? this.id,
      friendshipId: friendshipId ?? this.friendshipId,
      username: username ?? this.username,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      status: status ?? this.status,
      isOnline: isOnline ?? this.isOnline,
      isSender: isSender ?? this.isSender,
      addedAt: addedAt ?? this.addedAt,
    );
  }
}
