import 'dart:async';
import 'package:flutter/material.dart';
import '../models/message.dart';
import '../services/message_service.dart';

class ChatProvider extends ChangeNotifier {
  final MessageService _messageService = MessageService();
  final Map<String, List<Message>> _conversations = {};
  List<Conversation> _allConversations = [];
  bool _isLoading = false;
  String? _currentUserId;
  String? _currentUserName;
  Timer? _pollingTimer;

  bool get isLoading => _isLoading;
  List<Conversation> get allConversations => _allConversations;

  void init(String userId, String userName) {
    if (_currentUserId == userId) return; // Éviter réinitialisation
    
    debugPrint('🔧 ChatProvider.init: userId=$userId, userName=$userName');
    _currentUserId = userId;
    _currentUserName = userName;
    loadAllConversations();
    startPolling();
  }

  void startPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      loadAllConversations();
    });
  }

  void stopPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
  }

  @override
  void dispose() {
    stopPolling();
    super.dispose();
  }

  Future<void> loadAllConversations() async {
    if (_currentUserId == null) return;

    try {
      final response = await _messageService.getConversations(_currentUserId!);
      if (response.success && response.data != null) {
        _allConversations = (response.data as List)
            .map((json) => Conversation.fromJson(json))
            .toList();
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Erreur chargement conversations: $e');
    }
  }

  Future<void> loadConversation(String otherUserId) async {
    if (_currentUserId == null) return;

    try {
      _isLoading = true;
      notifyListeners();

      final response = await _messageService.getConversation(
        _currentUserId!,
        otherUserId,
      );

      if (response.success && response.data != null) {
        _conversations[otherUserId] = (response.data as List)
            .map((json) => Message.fromJson(json))
            .toList();
      }
    } catch (e) {
      debugPrint('Erreur chargement conversation: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  List<Message> getMessages(String friendId) {
    return _conversations[friendId] ?? [];
  }

  Message? getLastMessage(String friendId) {
    final messages = _conversations[friendId];
    if (messages == null || messages.isEmpty) return null;
    return messages.last;
  }

  int getUnreadCount(String friendId) {
    final conv = _allConversations.firstWhere(
      (c) => c.otherUserId == friendId,
      orElse: () => Conversation(
        otherUserId: friendId,
        otherUserName: '',
        lastMessage: '',
        lastMessageDate: DateTime.now(),
      ),
    );
    return conv.unreadCount;
  }

  List<Conversation> getConversations(List<dynamic> friends) {
    return _allConversations;
  }

  Future<bool> sendMessage(String receiverId, String receiverName, String content) async {
    debugPrint('📤 Tentative envoi message: userId=$_currentUserId, userName=$_currentUserName');
    
    if (content.trim().isEmpty || _currentUserId == null || _currentUserName == null) {
      debugPrint('❌ Envoi annulé: contenu vide ou user non défini');
      return false;
    }

    try {
      debugPrint('📨 Envoi vers $receiverName ($receiverId): "${content.trim()}"');
      
      final response = await _messageService.sendMessage(
        senderId: _currentUserId!,
        senderName: _currentUserName!,
        receiverId: receiverId,
        receiverName: receiverName,
        message: content.trim(),
      );

      debugPrint('📬 Réponse serveur: success=${response.success}, message=${response.message}');

      if (response.success) {
        // Petit délai pour laisser le serveur traiter
        await Future.delayed(const Duration(milliseconds: 200));
        
        // Recharger la conversation
        await loadConversation(receiverId);
        await loadAllConversations();
        notifyListeners();
        debugPrint('✅ Message envoyé et conversation rechargée');
        return true;
      }
      debugPrint('❌ Échec serveur: ${response.message}');
      return false;
    } catch (e) {
      debugPrint('❌ Erreur envoi message: $e');
      return false;
    }
  }

  Future<void> markAsRead(String otherUserId) async {
    if (_currentUserId == null) return;

    try {
      await _messageService.markAsRead(_currentUserId!, otherUserId);
      await loadAllConversations();
    } catch (e) {
      debugPrint('Erreur marquage lu: $e');
    }
  }

  Future<void> deleteConversation(String otherUserId) async {
    if (_currentUserId == null) return;

    try {
      await _messageService.deleteConversation(_currentUserId!, otherUserId);
      _conversations.remove(otherUserId);
      await loadAllConversations();
    } catch (e) {
      debugPrint('Erreur suppression conversation: $e');
    }
  }

  Future<int> getUnreadMessageCount() async {
    if (_currentUserId == null) return 0;

    try {
      final response = await _messageService.getUnreadCount(_currentUserId!);
      if (response.success && response.data != null) {
        return response.data['count'] ?? 0;
      }
    } catch (e) {
      debugPrint('Erreur comptage messages non lus: $e');
    }
    return 0;
  }
}
