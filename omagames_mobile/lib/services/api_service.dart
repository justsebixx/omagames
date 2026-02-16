import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  static const String baseUrl = 'http://87.106.90.220:8080/api';

  String? _authToken;

  void setAuthToken(String? token) {
    _authToken = token;
  }

  Map<String, String> get _headers {
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (_authToken != null) {
      headers['Authorization'] = 'Bearer $_authToken';
    }
    return headers;
  }

  // ==================== Authentification ====================

  /// Login avec email et mot de passe
  /// Retourne AuthResponse avec token et user info
  Future<ApiResponse> login(String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      );

      return _parseResponse(response);
    } catch (e) {
      return ApiResponse(
        success: false,
        message: 'Erreur de connexion: $e',
        data: null,
      );
    }
  }

  /// Inscription d'un nouvel utilisateur
  Future<ApiResponse> register({
    required String email,
    required String password,
    required String username,
    required String firstname,
    String? lastname,
    String? location,
    String? birthDate,
    String? phoneNumber,
  }) async {
    try {
      final Map<String, dynamic> requestBody = {
        'email': email,
        'password': password,
        'username': username,
        'firstName': firstname,
      };

      // Ajouter seulement les champs non-null pour éviter les contraintes de base de données
      if (lastname != null && lastname.isNotEmpty)
        requestBody['lastName'] = lastname;
      if (location != null && location.isNotEmpty)
        requestBody['location'] = location;
      if (birthDate != null && birthDate.isNotEmpty)
        requestBody['birthDate'] = birthDate;
      if (phoneNumber != null && phoneNumber.isNotEmpty)
        requestBody['phoneNumber'] = phoneNumber;

      final response = await http.post(
        Uri.parse('$baseUrl/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(requestBody),
      );

      return _parseResponse(response);
    } catch (e) {
      return ApiResponse(
        success: false,
        message: 'Erreur d\'inscription: $e',
        data: null,
      );
    }
  }

  // ==================== Utilisateurs ====================

  /// Récupère les informations d'un utilisateur par son ID (UUID)
  Future<ApiResponse> getUserById(String userId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/utilisateurs/$userId'),
        headers: _headers,
      );

      return _parseResponse(response);
    } catch (e) {
      return ApiResponse(
        success: false,
        message: 'Erreur de récupération de l\'utilisateur: $e',
        data: null,
      );
    }
  }

  /// Recherche un utilisateur par username (via l'endpoint players)
  Future<ApiResponse> getPlayerByUsername(String username) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/players/username/$username'),
        headers: _headers,
      );

      return _parseResponse(response);
    } catch (e) {
      return ApiResponse(
        success: false,
        message: 'Erreur de recherche: $e',
        data: null,
      );
    }
  }

  /// Recherche un joueur par userTag
  Future<ApiResponse> getPlayerByUserTag(String userTag) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/players/usertag/$userTag'),
        headers: _headers,
      );

      return _parseResponse(response);
    } catch (e) {
      return ApiResponse(
        success: false,
        message: 'Erreur de recherche: $e',
        data: null,
      );
    }
  }

  /// Recherche un utilisateur par email
  Future<ApiResponse> getUserByEmail(String email) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/utilisateurs/email/$email'),
        headers: _headers,
      );

      return _parseResponse(response);
    } catch (e) {
      return ApiResponse(
        success: false,
        message: 'Erreur de recherche: $e',
        data: null,
      );
    }
  }

  // ==================== Amitiés (Friendships) ====================

  /// Récupère les amitiés acceptées d'un utilisateur
  Future<ApiResponse> getAcceptedFriendships(String userId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/friendships/accepted/$userId'),
        headers: _headers,
      );

      return _parseResponse(response);
    } catch (e) {
      return ApiResponse(
        success: false,
        message: 'Erreur de récupération des amis: $e',
        data: null,
      );
    }
  }

  /// Récupère les demandes d'amitié en attente (reçues)
  Future<ApiResponse> getPendingRequests(String userId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/friendships/pending/$userId'),
        headers: _headers,
      );

      return _parseResponse(response);
    } catch (e) {
      return ApiResponse(
        success: false,
        message: 'Erreur de récupération des demandes: $e',
        data: null,
      );
    }
  }

  /// Envoyer une demande d'amitié
  Future<ApiResponse> createFriendshipRequest(
    String requesterId,
    String receiverId,
  ) async {
    try {
      final response = await http.post(
        Uri.parse(
          '$baseUrl/friendships?userIdRequester=$requesterId&userIdReceiver=$receiverId',
        ),
        headers: _headers,
      );

      return _parseResponse(response);
    } catch (e) {
      return ApiResponse(
        success: false,
        message: 'Erreur d\'envoi de la demande: $e',
        data: null,
      );
    }
  }

  /// Accepter une demande d'amitié
  Future<ApiResponse> acceptFriendship(int friendshipId) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/friendships/$friendshipId/accept'),
        headers: _headers,
      );

      return _parseResponse(response);
    } catch (e) {
      return ApiResponse(
        success: false,
        message: 'Erreur d\'acceptation: $e',
        data: null,
      );
    }
  }

  /// Bloquer un utilisateur via la relation d'amitié
  Future<ApiResponse> blockFriendship(int friendshipId, String blockerUserId) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/friendships/$friendshipId/block?blockerUserId=$blockerUserId'),
        headers: _headers,
      );

      return _parseResponse(response);
    } catch (e) {
      return ApiResponse(
        success: false,
        message: 'Erreur de blocage: $e',
        data: null,
      );
    }
  }

  /// Supprimer une amitié
  Future<ApiResponse> deleteFriendship(int friendshipId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/friendships/$friendshipId'),
        headers: _headers,
      );

      return _parseResponse(response);
    } catch (e) {
      return ApiResponse(
        success: false,
        message: 'Erreur de suppression: $e',
        data: null,
      );
    }
  }

  // ==================== Stats / Historique ====================

  /// Récupère les statistiques de jeu d'un joueur
  Future<ApiResponse> getPlayerStats(int playerId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/stats/player/$playerId'),
        headers: _headers,
      );

      return _parseResponse(response);
    } catch (e) {
      return ApiResponse(
        success: false,
        message: 'Erreur de récupération des stats: $e',
        data: null,
      );
    }
  }

  /// Récupère les informations d'un joueur par userId
  Future<ApiResponse> getPlayerByUserId(String userId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/players/user/$userId'),
        headers: _headers,
      );

      return _parseResponse(response);
    } catch (e) {
      return ApiResponse(
        success: false,
        message: 'Erreur de récupération du joueur: $e',
        data: null,
      );
    }
  }

  /// Récupère les demandes d'amitié envoyées
  Future<ApiResponse> getFriendshipsSent(String userId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/friendships/sent/$userId'),
        headers: _headers,
      );

      return _parseResponse(response);
    } catch (e) {
      return ApiResponse(
        success: false,
        message: 'Erreur de récupération des demandes envoyées: $e',
        data: null,
      );
    }
  }
  /// Vérifie si un blocage existe entre deux utilisateurs (dans les deux sens)
  Future<ApiResponse> isBlockedBetween(String userId1, String userId2) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/friendships/is-blocked?userId1=$userId1&userId2=$userId2'),
        headers: _headers,
      );

      return _parseResponse(response);
    } catch (e) {
      return ApiResponse(
        success: false,
        message: 'Erreur de vérification: $e',
        data: null,
      );
    }
  }

  /// Récupère les utilisateurs bloqués
  Future<ApiResponse> getBlockedFriendships(String userId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/friendships/blocked/$userId'),
        headers: _headers,
      );

      return _parseResponse(response);
    } catch (e) {
      return ApiResponse(
        success: false,
        message: 'Erreur de récupération des utilisateurs bloqués: $e',
        data: null,
      );
    }
  }
  // ==================== QR Code Login ====================

  /// Approuve une session QR scannée depuis l'app mobile
  /// [host] est l'URL du backend Node.js (parsée du QR code)
  /// [sessionId] et [secret] viennent du QR code scanné
  Future<ApiResponse> approveQRLogin(String host, String sessionId, String secret) async {
    try {
      final response = await http.post(
        Uri.parse('$host/api/auth/qr/approve'),
        headers: _headers,
        body: jsonEncode({
          'sessionId': sessionId,
          'secret': secret,
        }),
      );

      return _parseResponse(response);
    } catch (e) {
      return ApiResponse(
        success: false,
        message: 'Erreur d\'approbation QR: $e',
        data: null,
      );
    }
  }

  // ==================== Utilitaires ====================

  ApiResponse _parseResponse(http.Response response) {
    try {
      final json = jsonDecode(response.body);
      return ApiResponse(
        success:
            json['success'] ??
            (response.statusCode >= 200 && response.statusCode < 300),
        message: json['message'] ?? '',
        data: json['data'],
      );
    } catch (e) {
      return ApiResponse(
        success: response.statusCode >= 200 && response.statusCode < 300,
        message: 'Erreur de parsing: $e',
        data: null,
      );
    }
  }
}

class ApiResponse {
  final bool success;
  final String message;
  final dynamic data;

  ApiResponse({
    required this.success,
    required this.message,
    required this.data,
  });
}
