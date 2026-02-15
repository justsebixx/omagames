import 'package:flutter/material.dart';
import '../models/friend.dart';
import '../services/api_service.dart';

class FriendProvider extends ChangeNotifier {
  List<Friend> _friends = [];
  List<Friend> _pendingFriends = [];
  final List<Friend> _blockedUsers = [];
  bool _isLoading = false;
  bool _isInitialized = false;
  String? _error;
  String? _currentUserId;
  ApiService? _apiService;

  List<Friend> get friends => _friends;
  List<Friend> get pendingRequests => _pendingFriends;
  List<Friend> get blockedUsers => _blockedUsers;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Initialise le provider avec les infos de l'utilisateur courant
  void init(String userId, ApiService apiService) {
    _currentUserId = userId;
    _apiService = apiService;
    if (!_isInitialized) {
      loadFriends();
    }
  }

  /// Charge tous les amis et demandes depuis l'API
  Future<void> loadFriends() async {
    if (_currentUserId == null || _apiService == null) return;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // Appels parallèles pour les amis acceptés, en attente (reçues) et envoyées
      final results = await Future.wait([
        _apiService!.getAcceptedFriendships(_currentUserId!),
        _apiService!.getPendingRequests(_currentUserId!),
        _apiService!.getFriendshipsSent(_currentUserId!),
      ]);

      final acceptedResponse = results[0];
      final pendingResponse = results[1];
      final sentResponse = results[2];

      // Parser les amis acceptés
      if (acceptedResponse.success && acceptedResponse.data != null) {
        final List<dynamic> acceptedData = acceptedResponse.data is List
            ? acceptedResponse.data
            : [acceptedResponse.data];

        _friends = await _parseFriendships(acceptedData);
      } else {
        _friends = [];
      }

      // Parser les demandes en attente (reçues + envoyées)
      final List<Friend> allPending = [];

      // 1. Demandes reçues
      if (pendingResponse.success && pendingResponse.data != null) {
        final List<dynamic> pendingData = pendingResponse.data is List
            ? pendingResponse.data
            : [pendingResponse.data];

        final received = await _parseFriendships(pendingData);
        allPending.addAll(received);
      }

      // 2. Demandes envoyées
      if (sentResponse.success && sentResponse.data != null) {
        final List<dynamic> sentData = sentResponse.data is List
            ? sentResponse.data
            : [sentResponse.data];

        final sent = await _parseFriendships(sentData);
        // Éviter les doublons (au cas où l'API renvoie la même amitié dans les deux listes)
        for (final s in sent) {
          if (!allPending.any((p) => p.friendshipId == s.friendshipId)) {
            allPending.add(s);
          }
        }
      }

      _pendingFriends = allPending;

      _isInitialized = true;
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = 'Erreur de chargement: $e';
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Parse une liste de Friendship JSON et récupère les usernames
  Future<List<Friend>> _parseFriendships(List<dynamic> friendshipsData) async {
    final List<Friend> friends = [];

    for (final json in friendshipsData) {
      if (json is! Map<String, dynamic>) continue;

      // Déterminer l'ID de l'ami
      final requesterId = json['userIdRequester']?.toString() ?? '';
      final receiverId = json['userIdReceiver']?.toString() ?? '';
      final friendUserId = (requesterId == _currentUserId)
          ? receiverId
          : requesterId;

      // Récupérer le username de l'ami
      String friendUsername = 'Utilisateur';
      String? friendAvatarUrl;

      try {
        final userResponse = await _apiService!.getUserById(friendUserId);
        if (userResponse.success && userResponse.data != null) {
          final userData = userResponse.data is Map<String, dynamic>
              ? userResponse.data
              : null;
          if (userData != null) {
            friendUsername =
                userData['username']?.toString() ??
                userData['firstName']?.toString() ??
                'Utilisateur';
            friendAvatarUrl = userData['avatarUrl']?.toString();
          }
        }
      } catch (_) {
        // Fallback : garder le username par défaut
      }

      friends.add(
        Friend.fromFriendshipJson(
          json,
          _currentUserId!,
          friendUsername: friendUsername,
          friendAvatarUrl: friendAvatarUrl,
        ),
      );
    }

    return friends;
  }

  /// Envoyer une demande d'amitié par UUID du receiver
  Future<bool> sendFriendRequest(String receiverUserId) async {
    if (_currentUserId == null || _apiService == null) return false;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _apiService!.createFriendshipRequest(
        _currentUserId!,
        receiverUserId,
      );

      _isLoading = false;

      if (!response.success) {
        _error = response.message.isNotEmpty
            ? response.message
            : 'Erreur d\'envoi de la demande';
        notifyListeners();
        return false;
      }

      // Recharger la liste
      await loadFriends();
      return true;
    } catch (e) {
      _error = 'Erreur: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Ajouter un ami par username, email, userTag ou UUID
  Future<bool> addFriend(String input) async {
    if (_currentUserId == null || _apiService == null) {
      _error = 'Erreur: non connecté. Veuillez vous reconnecter.';
      debugPrint(
        '[FriendProvider] addFriend failed: currentUserId=$_currentUserId, apiService=$_apiService',
      );
      notifyListeners();
      return false;
    }
    if (input.trim().isEmpty) {
      _error = 'Le nom d\'utilisateur est requis';
      notifyListeners();
      return false;
    }

    final searchInput = input.trim();

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      String? receiverUserId;

      // Stratégie 1 : Si l'input ressemble à un UUID, l'utiliser directement
      final uuidRegex = RegExp(
        r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
      );
      if (uuidRegex.hasMatch(searchInput)) {
        receiverUserId = searchInput;
      }

      // Stratégie 2 : Recherche par username via players
      if (receiverUserId == null) {
        final playerResponse = await _apiService!.getPlayerByUsername(
          searchInput,
        );
        if (playerResponse.success && playerResponse.data != null) {
          final playerData = playerResponse.data is Map<String, dynamic>
              ? playerResponse.data as Map<String, dynamic>
              : null;
          if (playerData != null) {
            receiverUserId = (playerData['userId'] ?? playerData['user_id'])
                ?.toString();
          }
        }
      }

      // Stratégie 3 : Recherche par userTag via players
      if (receiverUserId == null) {
        final tagResponse = await _apiService!.getPlayerByUserTag(searchInput);
        if (tagResponse.success && tagResponse.data != null) {
          final tagData = tagResponse.data is Map<String, dynamic>
              ? tagResponse.data as Map<String, dynamic>
              : null;
          if (tagData != null) {
            receiverUserId = (tagData['userId'] ?? tagData['user_id'])
                ?.toString();
          }
        }
      }

      // Stratégie 4 : Recherche par email via utilisateurs
      if (receiverUserId == null && searchInput.contains('@')) {
        final emailResponse = await _apiService!.getUserByEmail(searchInput);
        if (emailResponse.success && emailResponse.data != null) {
          final userData = emailResponse.data is Map<String, dynamic>
              ? emailResponse.data as Map<String, dynamic>
              : null;
          if (userData != null) {
            receiverUserId = (userData['id'] ?? userData['userId'])?.toString();
          }
        }
      }

      if (receiverUserId == null || receiverUserId.isEmpty) {
        _error = 'Utilisateur "$searchInput" introuvable';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      if (receiverUserId == _currentUserId) {
        _error = 'Vous ne pouvez pas vous ajouter vous-même';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      // Vérifier si déjà ami
      final alreadyFriend =
          _friends.any((f) => f.id == receiverUserId) ||
          _pendingFriends.any((f) => f.id == receiverUserId);
      if (alreadyFriend) {
        _error = 'Cet utilisateur est déjà dans votre liste';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      // Envoyer la demande
      final response = await _apiService!.createFriendshipRequest(
        _currentUserId!,
        receiverUserId,
      );

      _isLoading = false;

      if (!response.success) {
        _error = response.message.isNotEmpty
            ? response.message
            : 'Erreur d\'envoi de la demande';
        notifyListeners();
        return false;
      }

      // Recharger la liste
      await loadFriends();
      return true;
    } catch (e) {
      _error = 'Erreur: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Accepter une demande d'amitié
  Future<void> acceptFriend(String friendId) async {
    if (_apiService == null) return;

    // Trouver la demande par le friendId (userId de l'ami)
    final friend = _pendingFriends.firstWhere(
      (f) => f.id == friendId,
      orElse: () => Friend(
        id: '',
        username: '',
        status: FriendStatus.pending,
        addedAt: DateTime.now(),
      ),
    );

    if (friend.id.isEmpty || friend.friendshipId == 0) return;

    try {
      final response = await _apiService!.acceptFriendship(friend.friendshipId);
      if (response.success) {
        await loadFriends();
      } else {
        _error = response.message;
        notifyListeners();
      }
    } catch (e) {
      _error = 'Erreur: $e';
      notifyListeners();
    }
  }

  /// Supprimer une amitié
  Future<void> removeFriend(String friendId) async {
    if (_apiService == null) return;

    // Chercher dans les amis et les demandes en attente
    Friend? friend;
    try {
      friend = _friends.firstWhere((f) => f.id == friendId);
    } catch (_) {
      try {
        friend = _pendingFriends.firstWhere((f) => f.id == friendId);
      } catch (_) {
        return;
      }
    }

    if (friend.friendshipId == 0) return;

    try {
      final response = await _apiService!.deleteFriendship(friend.friendshipId);
      if (response.success) {
        await loadFriends();
      } else {
        _error = response.message;
        notifyListeners();
      }
    } catch (e) {
      _error = 'Erreur: $e';
      notifyListeners();
    }
  }

  /// Bloquer un utilisateur
  Future<void> blockUser(String friendId) async {
    if (_apiService == null) return;

    Friend? friend;
    try {
      friend = _friends.firstWhere((f) => f.id == friendId);
    } catch (_) {
      try {
        friend = _pendingFriends.firstWhere((f) => f.id == friendId);
      } catch (_) {
        return;
      }
    }

    if (friend.friendshipId == 0) return;

    try {
      final response = await _apiService!.blockFriendship(friend.friendshipId);
      if (response.success) {
        await loadFriends();
      } else {
        _error = response.message;
        notifyListeners();
      }
    } catch (e) {
      _error = 'Erreur: $e';
      notifyListeners();
    }
  }

  /// Débloquer un utilisateur (supprime la relation)
  Future<void> unblockUser(String friendId) async {
    if (_apiService == null) return;

    Friend? friend;
    try {
      friend = _blockedUsers.firstWhere((f) => f.id == friendId);
    } catch (_) {
      return;
    }

    if (friend.friendshipId == 0) return;

    try {
      final response = await _apiService!.deleteFriendship(friend.friendshipId);
      if (response.success) {
        await loadFriends();
      } else {
        _error = response.message;
        notifyListeners();
      }
    } catch (e) {
      _error = 'Erreur: $e';
      notifyListeners();
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }
}
