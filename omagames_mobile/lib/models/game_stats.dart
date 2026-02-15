class GameStats {
  final int id;
  final int playerId;
  final int gameId;
  final String? gameName;
  final int gamesPlayed;
  final int gamesWon;
  final int totalScore;
  final int secondsPlayed;
  final DateTime? lastPlayed;

  GameStats({
    required this.id,
    required this.playerId,
    required this.gameId,
    this.gameName,
    required this.gamesPlayed,
    required this.gamesWon,
    required this.totalScore,
    required this.secondsPlayed,
    this.lastPlayed,
  });

  double get winRate {
    if (gamesPlayed == 0) return 0.0;
    return (gamesWon / gamesPlayed) * 100;
  }

  String get formattedPlayTime {
    final hours = secondsPlayed ~/ 3600;
    final minutes = (secondsPlayed % 3600) ~/ 60;
    if (hours > 0) {
      return '${hours}h ${minutes}m';
    }
    return '${minutes}m';
  }

  factory GameStats.fromJson(Map<String, dynamic> json) {
    return GameStats(
      id: json['id'] ?? 0,
      playerId: json['playerId'] ?? json['player_id'] ?? 0,
      gameId: json['gameId'] ?? json['game_id'] ?? 0,
      gameName: json['gameName']?.toString() ?? json['game_name']?.toString(),
      gamesPlayed: json['gamesPlayed'] ?? json['games_played'] ?? 0,
      gamesWon: json['gamesWon'] ?? json['games_won'] ?? 0,
      totalScore: json['totalScore'] ?? json['total_score'] ?? 0,
      secondsPlayed: json['secondsPlayed'] ?? json['seconds_played'] ?? 0,
      lastPlayed: json['lastPlayed'] != null
          ? DateTime.tryParse(json['lastPlayed'].toString())
          : (json['last_played'] != null
                ? DateTime.tryParse(json['last_played'].toString())
                : null),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'playerId': playerId,
      'gameId': gameId,
      'gameName': gameName,
      'gamesPlayed': gamesPlayed,
      'gamesWon': gamesWon,
      'totalScore': totalScore,
      'secondsPlayed': secondsPlayed,
      'lastPlayed': lastPlayed?.toIso8601String(),
    };
  }
}
