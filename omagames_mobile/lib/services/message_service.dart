import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/message.dart';

class MessageService {
  static const String baseUrl = 'http://87.106.90.220:5000/api/messages';

  // Envoyer un message
  Future<ApiResponse> sendMessage({
    required String senderId,
    required String senderName,
    required String receiverId,
    required String receiverName,
    required String message,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/send'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'senderId': senderId,
          'senderName': senderName,
          'receiverId': receiverId,
          'receiverName': receiverName,
          'message': message,
        }),
      );

      return _parseResponse(response);
    } catch (e) {
      return ApiResponse(
        success: false,
        message: 'Erreur envoi message: $e',
        data: null,
      );
    }
  }

  // Récupérer une conversation
  Future<ApiResponse> getConversation(
    String userId,
    String otherUserId, {
    int limit = 100,
    int skip = 0,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/conversation/$userId/$otherUserId?limit=$limit&skip=$skip'),
        headers: {'Content-Type': 'application/json'},
      );

      return _parseResponse(response);
    } catch (e) {
      return ApiResponse(
        success: false,
        message: 'Erreur récupération conversation: $e',
        data: null,
      );
    }
  }

  // Récupérer toutes les conversations
  Future<ApiResponse> getConversations(String userId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/conversations/$userId'),
        headers: {'Content-Type': 'application/json'},
      );

      return _parseResponse(response);
    } catch (e) {
      return ApiResponse(
        success: false,
        message: 'Erreur récupération conversations: $e',
        data: null,
      );
    }
  }

  // Marquer les messages comme lus
  Future<ApiResponse> markAsRead(String userId, String otherUserId) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/read/$userId/$otherUserId'),
        headers: {'Content-Type': 'application/json'},
      );

      return _parseResponse(response);
    } catch (e) {
      return ApiResponse(
        success: false,
        message: 'Erreur marquage lu: $e',
        data: null,
      );
    }
  }

  // Supprimer une conversation
  Future<ApiResponse> deleteConversation(String userId, String otherUserId) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/conversation/$userId/$otherUserId'),
        headers: {'Content-Type': 'application/json'},
      );

      return _parseResponse(response);
    } catch (e) {
      return ApiResponse(
        success: false,
        message: 'Erreur suppression conversation: $e',
        data: null,
      );
    }
  }

  // Compter les messages non lus
  Future<ApiResponse> getUnreadCount(String userId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/unread/$userId'),
        headers: {'Content-Type': 'application/json'},
      );

      return _parseResponse(response);
    } catch (e) {
      return ApiResponse(
        success: false,
        message: 'Erreur comptage messages non lus: $e',
        data: null,
      );
    }
  }

  ApiResponse _parseResponse(http.Response response) {
    try {
      final json = jsonDecode(response.body);
      return ApiResponse(
        success: json['success'] ?? (response.statusCode >= 200 && response.statusCode < 300),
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
