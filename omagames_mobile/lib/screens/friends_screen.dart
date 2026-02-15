import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/friend_provider.dart';
import '../models/friend.dart';
import '../theme/app_theme.dart';
import 'conversation_screen.dart';

class FriendsScreen extends StatefulWidget {
  const FriendsScreen({super.key});

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends State<FriendsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);

    // Initialiser le FriendProvider avec l'userId et l'ApiService
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final authProvider = context.read<AuthProvider>();
      final friendProvider = context.read<FriendProvider>();
      if (authProvider.userId != null) {
        friendProvider.init(authProvider.userId!, authProvider.apiService);
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showAddFriendDialog() {
    final controller = TextEditingController();
    // Capturer le ScaffoldMessenger depuis le contexte parent (pas celui du dialog)
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Ajouter un ami'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                hintText: 'Username, email ou tag',
                prefixIcon: Icon(Icons.person_search_rounded),
              ),
              autofocus: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Annuler'),
          ),
          Consumer<FriendProvider>(
            builder: (context, provider, _) {
              return ElevatedButton(
                onPressed: provider.isLoading
                    ? null
                    : () async {
                        provider.clearError();
                        final success = await provider.addFriend(
                          controller.text,
                        );
                        if (success && dialogContext.mounted) {
                          Navigator.pop(dialogContext);
                          scaffoldMessenger.showSnackBar(
                            const SnackBar(
                              content: Text('Demande d\'ami envoyée !'),
                              backgroundColor: AppTheme.primaryColor,
                            ),
                          );
                        } else if (dialogContext.mounted) {
                          // Toujours afficher une erreur si le succès est false
                          final errorMsg = provider.error ?? 'Erreur inconnue';
                          scaffoldMessenger.showSnackBar(
                            SnackBar(
                              content: Text(errorMsg),
                              backgroundColor: AppTheme.accentColor,
                            ),
                          );
                        }
                      },
                child: provider.isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Ajouter'),
              );
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Amis'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              context.read<FriendProvider>().loadFriends();
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Tous'),
            Tab(text: 'En attente'),
            Tab(text: 'Bloqués'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddFriendDialog,
        child: const Icon(Icons.person_add_rounded),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _FriendsListTab(),
          _PendingRequestsTab(),
          _BlockedUsersTab(),
        ],
      ),
    );
  }
}

class _FriendsListTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<FriendProvider>(
      builder: (context, provider, _) {
        if (provider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final friends = provider.friends;

        if (friends.isEmpty) {
          return _EmptyState(
            icon: Icons.people_outline,
            title: 'Aucun ami',
            subtitle: 'Ajoutez des amis pour jouer ensemble !',
          );
        }

        return RefreshIndicator(
          onRefresh: () => provider.loadFriends(),
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: friends.length,
            itemBuilder: (context, index) {
              return _FriendTile(friend: friends[index]);
            },
          ),
        );
      },
    );
  }
}

class _PendingRequestsTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<FriendProvider>(
      builder: (context, provider, _) {
        if (provider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final pending = provider.pendingRequests;

        if (pending.isEmpty) {
          return _EmptyState(
            icon: Icons.hourglass_empty_rounded,
            title: 'Aucune demande',
            subtitle: 'Les demandes d\'amis apparaîtront ici',
          );
        }

        return RefreshIndicator(
          onRefresh: () => provider.loadFriends(),
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: pending.length,
            itemBuilder: (context, index) {
              return _PendingRequestTile(friend: pending[index]);
            },
          ),
        );
      },
    );
  }
}

class _BlockedUsersTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<FriendProvider>(
      builder: (context, provider, _) {
        if (provider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final blocked = provider.blockedUsers;

        if (blocked.isEmpty) {
          return _EmptyState(
            icon: Icons.block_rounded,
            title: 'Aucun utilisateur bloqué',
            subtitle: 'Les utilisateurs bloqués apparaîtront ici',
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: blocked.length,
          itemBuilder: (context, index) {
            return _BlockedUserTile(friend: blocked[index]);
          },
        );
      },
    );
  }
}

class _FriendTile extends StatelessWidget {
  final Friend friend;

  const _FriendTile({required this.friend});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Stack(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.2),
              child: Text(
                friend.username.isNotEmpty
                    ? friend.username[0].toUpperCase()
                    : '?',
                style: const TextStyle(
                  color: AppTheme.primaryColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ),
            if (friend.isOnline)
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: Colors.green,
                    border: Border.all(
                      color: Theme.of(context).scaffoldBackgroundColor,
                      width: 2,
                    ),
                    borderRadius: BorderRadius.circular(7),
                  ),
                ),
              ),
          ],
        ),
        title: Text(
          friend.username,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          friend.isOnline ? 'En ligne' : 'Hors ligne',
          style: TextStyle(color: friend.isOnline ? Colors.green : null),
        ),
        trailing: PopupMenuButton(
          icon: const Icon(Icons.more_vert),
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'message',
              child: Row(
                children: [
                  Icon(Icons.message_rounded),
                  SizedBox(width: 12),
                  Text('Envoyer un message'),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'block',
              child: Row(
                children: [
                  Icon(Icons.block_rounded, color: Colors.orange),
                  SizedBox(width: 12),
                  Text('Bloquer'),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'remove',
              child: Row(
                children: [
                  Icon(Icons.person_remove_rounded, color: Colors.red),
                  SizedBox(width: 12),
                  Text('Supprimer'),
                ],
              ),
            ),
          ],
          onSelected: (value) {
            final provider = context.read<FriendProvider>();
            switch (value) {
              case 'message':
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ConversationScreen(
                      friendId: friend.id,
                      friendUsername: friend.username,
                    ),
                  ),
                );
                break;
              case 'block':
                provider.blockUser(friend.id);
                break;
              case 'remove':
                provider.removeFriend(friend.id);
                break;
            }
          },
        ),
      ),
    );
  }
}

class _PendingRequestTile extends StatelessWidget {
  final Friend friend;

  const _PendingRequestTile({required this.friend});

  @override
  Widget build(BuildContext context) {
    final isSender = friend.isSender;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          radius: 24,
          backgroundColor: AppTheme.secondaryColor.withValues(alpha: 0.2),
          child: Text(
            friend.username.isNotEmpty ? friend.username[0].toUpperCase() : '?',
            style: const TextStyle(
              color: AppTheme.secondaryColor,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
        ),
        title: Text(
          friend.username,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          isSender ? 'Demande envoyée' : 'Demande reçue',
          style: TextStyle(
            color: isSender ? Colors.grey : AppTheme.primaryColor,
            fontStyle: isSender ? FontStyle.italic : FontStyle.normal,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!isSender)
              IconButton(
                icon: const Icon(
                  Icons.check_circle_rounded,
                  color: Colors.green,
                ),
                onPressed: () {
                  context.read<FriendProvider>().acceptFriend(friend.id);
                },
                tooltip: 'Accepter',
              ),
            IconButton(
              icon: Icon(
                Icons.cancel_rounded,
                color: isSender ? Colors.grey : Colors.red,
              ),
              onPressed: () {
                context.read<FriendProvider>().removeFriend(friend.id);
              },
              tooltip: isSender ? 'Annuler la demande' : 'Refuser',
            ),
          ],
        ),
      ),
    );
  }
}

class _BlockedUserTile extends StatelessWidget {
  final Friend friend;

  const _BlockedUserTile({required this.friend});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          radius: 24,
          backgroundColor: Colors.grey.withValues(alpha: 0.2),
          child: Text(
            friend.username.isNotEmpty ? friend.username[0].toUpperCase() : '?',
            style: const TextStyle(
              color: Colors.grey,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
        ),
        title: Text(
          friend.username,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: const Text('Utilisateur bloqué'),
        trailing: TextButton(
          onPressed: () {
            context.read<FriendProvider>().unblockUser(friend.id);
          },
          child: const Text('Débloquer'),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(
                icon,
                size: 40,
                color: AppTheme.primaryColor.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(
                  context,
                ).colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
