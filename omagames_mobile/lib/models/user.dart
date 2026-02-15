class User {
  final String id;
  final String email;
  final String username;
  final String? avatarUrl;
  final DateTime? createdAt;
  final int? playerId;
  final String? token;
  final String? firstName;
  final String? lastName;
  final DateTime? birthDate;
  final String? phoneNumber;

  User({
    required this.id,
    required this.email,
    required this.username,
    this.avatarUrl,
    this.createdAt,
    this.playerId,
    this.token,
    this.firstName,
    this.lastName,
    this.birthDate,
    this.phoneNumber,
  });

  /// Convertit une valeur dynamique en int? de manière sûre
  static int? _toIntOrNull(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is String) return int.tryParse(value);
    if (value is double) return value.toInt();
    return null;
  }

  factory User.fromJson(Map<String, dynamic> json) {
    // L'API peut retourner directement les données user ou via un objet 'user'
    final userData = json['user'] ?? json;

    return User(
      id: (userData['id'] ?? userData['userId'] ?? '').toString(),
      email: userData['email']?.toString() ?? '',
      username: userData['username']?.toString() ?? '',
      avatarUrl:
          userData['avatarUrl']?.toString() ??
          userData['avatar_url']?.toString(),
      createdAt: userData['createdAt'] != null
          ? DateTime.tryParse(userData['createdAt'].toString())
          : null,
      playerId: _toIntOrNull(userData['playerId'] ?? userData['player_id']),
      token: json['token']?.toString(),
      firstName:
          userData['firstName']?.toString() ??
          userData['first_name']?.toString(),
      lastName:
          userData['lastName']?.toString() ?? userData['last_name']?.toString(),
      birthDate: userData['birthDate'] != null
          ? DateTime.tryParse(userData['birthDate'].toString())
          : null,
      phoneNumber:
          userData['phoneNumber']?.toString() ??
          userData['phone_number']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'username': username,
      'avatarUrl': avatarUrl,
      'createdAt': createdAt?.toIso8601String(),
      'playerId': playerId,
      'token': token,
      'firstName': firstName,
      'lastName': lastName,
      'birthDate': birthDate?.toIso8601String(),
      'phoneNumber': phoneNumber,
    };
  }

  /// Retourne le nom d'affichage avec fallback
  String get displayName {
    if (username.isNotEmpty) return username;
    if (firstName != null && firstName!.isNotEmpty) return firstName!;
    if (email.isNotEmpty) return email.split('@').first;
    return 'Utilisateur';
  }

  User copyWith({
    String? id,
    String? email,
    String? username,
    String? avatarUrl,
    DateTime? createdAt,
    int? playerId,
    String? token,
    String? firstName,
    String? lastName,
    DateTime? birthDate,
    String? phoneNumber,
  }) {
    return User(
      id: id ?? this.id,
      email: email ?? this.email,
      username: username ?? this.username,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      createdAt: createdAt ?? this.createdAt,
      playerId: playerId ?? this.playerId,
      token: token ?? this.token,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      birthDate: birthDate ?? this.birthDate,
      phoneNumber: phoneNumber ?? this.phoneNumber,
    );
  }
}
