# Documentation des Endpoints API Omagames

Cette documentation liste tous les endpoints disponibles dans l'API Omagames.

---

## 🔐 Authentification (`/api/auth`)

### Inscription
- **POST** `/api/auth/register`
  - **Body**: `RegisterRequest` (email, password, username, etc.)
  - **Réponse**: `AuthResponse` (token, user info)
  - **Description**: Inscription d'un nouvel utilisateur

### Connexion
- **POST** `/api/auth/login`
  - **Body**: `LoginRequest` (email, password)
  - **Réponse**: `AuthResponse` (token, user info)
  - **Description**: Connexion d'un utilisateur

### Connexion Admin
- **POST** `/api/auth/admin/login`
  - **Body**: `LoginRequest` (email, password)
  - **Réponse**: `AuthResponse` (token, admin info)
  - **Description**: Connexion en tant qu'administrateur

### Changement de mot de passe
- **PUT** `/api/auth/password/{userId}`
  - **Params**: `oldPassword`, `newPassword`
  - **Description**: Modifier le mot de passe d'un utilisateur

---

## 👤 Utilisateurs (`/api/utilisateurs`)

### Créer un utilisateur
- **POST** `/api/utilisateurs`
  - **Body**: `Utilisateur`
  - **Réponse**: Utilisateur créé

### Lister tous les utilisateurs
- **GET** `/api/utilisateurs`
  - **Réponse**: Liste de tous les utilisateurs

### Obtenir un utilisateur par ID
- **GET** `/api/utilisateurs/{userId}`
  - **Réponse**: Détails de l'utilisateur

### Obtenir un utilisateur par email
- **GET** `/api/utilisateurs/email/{email}`
  - **Réponse**: Détails de l'utilisateur

### Mettre à jour un utilisateur
- **PUT** `/api/utilisateurs/{userId}`
  - **Body**: `Utilisateur`
  - **Réponse**: Utilisateur mis à jour

### Vérifier un utilisateur
- **PUT** `/api/utilisateurs/{userId}/verify`
  - **Réponse**: Utilisateur vérifié

### Supprimer un utilisateur
- **DELETE** `/api/utilisateurs/{userId}`
  - **Description**: Supprime un utilisateur

### Créer/Mettre à jour une adresse
- **POST** `/api/utilisateurs/{userId}/address`
  - **Body**: `UserAddress`
  - **Réponse**: Adresse enregistrée

### Obtenir l'adresse d'un utilisateur
- **GET** `/api/utilisateurs/{userId}/address`
  - **Réponse**: Adresse de l'utilisateur

---

## 👥 Amitiés (`/api/friendships`)

### Envoyer une demande d'amitié
- **POST** `/api/friendships`
  - **Params**: `userIdRequester`, `userIdReceiver`
  - **Réponse**: Demande d'amitié créée

### Accepter une demande d'amitié
- **PUT** `/api/friendships/{idFriendship}/accept`
  - **Réponse**: Amitié acceptée

### Bloquer un utilisateur
- **PUT** `/api/friendships/{idFriendship}/block`
  - **Réponse**: Utilisateur bloqué

### Obtenir les demandes envoyées
- **GET** `/api/friendships/sent/{userId}`
  - **Réponse**: Liste des demandes envoyées

### Obtenir les demandes reçues
- **GET** `/api/friendships/received/{userId}`
  - **Réponse**: Liste des demandes reçues

### Obtenir les amitiés acceptées
- **GET** `/api/friendships/accepted/{userId}`
  - **Réponse**: Liste des amis

### Obtenir les demandes en attente
- **GET** `/api/friendships/pending/{userId}`
  - **Réponse**: Liste des demandes en attente

### Obtenir les demandes envoyées en attente
- **GET** `/api/friendships/sent-pending/{userId}`
  - **Réponse**: Liste des demandes envoyées en attente

### Supprimer une amitié
- **DELETE** `/api/friendships/{idFriendship}`
  - **Description**: Supprime une amitié

---

## 🎮 Jeux (`/api/games`)

### Créer un jeu
- **POST** `/api/games`
  - **Body**: `Game`
  - **Réponse**: Jeu créé

### Lister tous les jeux
- **GET** `/api/games`
  - **Réponse**: Liste de tous les jeux

### Lister les jeux jouables
- **GET** `/api/games/playable`
  - **Réponse**: Liste des jeux jouables

### Obtenir un jeu par ID
- **GET** `/api/games/{idGames}`
  - **Réponse**: Détails du jeu

### Obtenir un jeu par nom
- **GET** `/api/games/name/{name}`
  - **Réponse**: Détails du jeu

### Obtenir les jeux par nombre de joueurs
- **GET** `/api/games/players/{playerCount}`
  - **Réponse**: Liste des jeux pour ce nombre de joueurs

### Mettre à jour un jeu
- **PUT** `/api/games/{idGames}`
  - **Body**: `Game`
  - **Réponse**: Jeu mis à jour

### Définir si un jeu est jouable
- **PUT** `/api/games/{idGames}/playable`
  - **Params**: `playable` (Boolean)
  - **Réponse**: Statut du jeu mis à jour

### Supprimer un jeu
- **DELETE** `/api/games/{idGames}`
  - **Description**: Supprime un jeu

---

## 🎯 Sessions de jeu (`/api/sessions`)

### Créer une session
- **POST** `/api/sessions`
  - **Body**: `{playerId, playerName, gameId, platform}` (optionnel)
  - **Réponse**: `{sessionId}`

### Heartbeat
- **PUT** `/api/sessions/{playerId}/heartbeat`
  - **Header**: `X-Session-UUID`
  - **Description**: Maintenir la session active

### Mettre à jour le statut
- **PUT** `/api/sessions/{playerId}/status`
  - **Header**: `X-Session-UUID`
  - **Params**: `status`
  - **Description**: Changer le statut de la session

### Définir le statut "prêt"
- **PUT** `/api/sessions/{sessionId}/ready`
  - **Params**: `isReady` (Boolean, défaut: true)
  - **Description**: Indiquer que le joueur est prêt

### Rejoindre une room
- **POST** `/api/sessions/{sessionId}/room/{roomId}/join`
  - **Réponse**: Confirmation de l'adhésion à la room

### Quitter une room
- **POST** `/api/sessions/{playerId}/room/{roomId}/leave`
  - **Description**: Quitter une room

### Lister les rooms
- **GET** `/api/sessions/rooms`
  - **Params**: `gameId` (optionnel)
  - **Réponse**: Liste des rooms actives

### Obtenir les joueurs d'une room
- **GET** `/api/sessions/room/{roomId}/players`
  - **Réponse**: Liste des joueurs dans la room

### Obtenir le nombre de joueurs dans une room
- **GET** `/api/sessions/room/{roomId}/count`
  - **Réponse**: Nombre de joueurs

### Obtenir les joueurs en ligne
- **GET** `/api/sessions/online`
  - **Params**: `gameId` (optionnel), `roomId` (optionnel)
  - **Réponse**: Liste des sessions en ligne

### Obtenir le nombre de joueurs en ligne
- **GET** `/api/sessions/online/count`
  - **Params**: `gameId` (optionnel)
  - **Réponse**: Nombre de joueurs en ligne

### Supprimer une session
- **DELETE** `/api/sessions/{playerId}`
  - **Header**: `X-Session-UUID`
  - **Description**: Supprimer une session

### Supprimer une room
- **DELETE** `/api/sessions/room/{roomId}`
  - **Description**: Supprimer une room

### Mettre à jour l'état du jeu
- **PUT** `/api/sessions/room/{roomId}/gamestate`
  - **Body**: `{playerId, playerName, snake, direction, score, food}`
  - **Description**: Mettre à jour l'état du jeu (Snake)

### Obtenir l'état du jeu
- **GET** `/api/sessions/room/{roomId}/gamestate`
  - **Réponse**: État du jeu pour tous les joueurs

### Mettre à jour la position de la nourriture
- **PUT** `/api/sessions/room/{roomId}/food`
  - **Body**: `{food: [x, y]}`
  - **Description**: Mettre à jour la position de la nourriture (Snake)

---

## 🏆 Leaderboard (`/api/leaderboard`)

### Mettre à jour le score
- **PUT** `/api/leaderboard/{gameId}/player/{playerId}/score`
  - **Params**: `score` (Integer)
  - **Description**: Définir le score d'un joueur

### Incrémenter le score
- **PUT** `/api/leaderboard/{gameId}/player/{playerId}/increment`
  - **Params**: `increment` (Integer)
  - **Description**: Ajouter des points au score

### Obtenir le top des joueurs
- **GET** `/api/leaderboard/{gameId}/top`
  - **Params**: `limit` (défaut: 10)
  - **Réponse**: Top N joueurs

### Obtenir le rang d'un joueur
- **GET** `/api/leaderboard/{gameId}/player/{playerId}/rank`
  - **Réponse**: Rang du joueur

### Obtenir le score d'un joueur
- **GET** `/api/leaderboard/{gameId}/player/{playerId}/score`
  - **Réponse**: Score du joueur

### Obtenir le top journalier
- **GET** `/api/leaderboard/{gameId}/daily/top`
  - **Params**: `limit` (défaut: 10)
  - **Réponse**: Top journalier

### Obtenir le top hebdomadaire
- **GET** `/api/leaderboard/{gameId}/weekly/top`
  - **Params**: `limit` (défaut: 10)
  - **Réponse**: Top hebdomadaire

### Retirer un joueur du leaderboard
- **DELETE** `/api/leaderboard/{gameId}/player/{playerId}`
  - **Description**: Supprimer un joueur du classement

### Obtenir le nombre total de joueurs
- **GET** `/api/leaderboard/{gameId}/total`
  - **Réponse**: Nombre total de joueurs dans le leaderboard

---

## 📊 Dashboard Leaderboard (`/api/dashboard`)

### Obtenir le leaderboard SQL
- **GET** `/api/dashboard/leaderboard/{gameId}`
  - **Params**: `page` (défaut: 0), `size` (défaut: 50)
  - **Réponse**: Page de résultats du leaderboard

### Rechercher un joueur dans le leaderboard
- **GET** `/api/dashboard/leaderboard/search`
  - **Params**: `username`
  - **Réponse**: Résultats de recherche

---

## 🎮 Joueurs (`/api/players`)

### Créer un joueur
- **POST** `/api/players`
  - **Body**: `PlayerEntity`
  - **Réponse**: Joueur créé

### Lister tous les joueurs
- **GET** `/api/players`
  - **Réponse**: Liste de tous les joueurs

### Lister les joueurs en jeu
- **GET** `/api/players/ingame`
  - **Réponse**: Liste des joueurs en jeu

### Obtenir un joueur par ID
- **GET** `/api/players/{playerId}`
  - **Réponse**: Détails du joueur

### Obtenir un joueur par username
- **GET** `/api/players/username/{username}`
  - **Réponse**: Détails du joueur

### Obtenir un joueur par userTag
- **GET** `/api/players/usertag/{userTag}`
  - **Réponse**: Détails du joueur

### Obtenir un joueur par userId
- **GET** `/api/players/user/{userId}`
  - **Réponse**: Détails du joueur

### Mettre à jour un joueur
- **PUT** `/api/players/{playerId}`
  - **Body**: `PlayerEntity`
  - **Réponse**: Joueur mis à jour

### Définir le statut "en jeu"
- **PUT** `/api/players/{playerId}/ingame`
  - **Params**: `inGame` (Boolean)
  - **Réponse**: Statut mis à jour

### Supprimer un joueur
- **DELETE** `/api/players/{playerId}`
  - **Description**: Supprime un joueur

---

## 📈 Statistiques de jeu (`/api/stats`)

### Créer/Mettre à jour des statistiques
- **POST** `/api/stats`
  - **Body**: `PlayerGameStats`
  - **Réponse**: Statistiques enregistrées

### Obtenir les stats par joueur
- **GET** `/api/stats/player/{playerId}`
  - **Réponse**: Toutes les stats du joueur

### Obtenir les stats par jeu
- **GET** `/api/stats/game/{gameId}`
  - **Réponse**: Stats de tous les joueurs pour ce jeu

### Obtenir les stats d'un joueur pour un jeu
- **GET** `/api/stats/player/{playerId}/game/{gameId}`
  - **Réponse**: Stats spécifiques

### Obtenir le leaderboard par score
- **GET** `/api/stats/leaderboard/{gameId}`
  - **Réponse**: Classement par score

### Obtenir le leaderboard par taux de victoire
- **GET** `/api/stats/leaderboard/{gameId}/winrate`
  - **Réponse**: Classement par winrate

### Enregistrer une partie jouée
- **POST** `/api/stats/record`
  - **Params**: `playerId`, `gameId`, `won`, `secondsPlayed` (optionnel)
  - **Réponse**: Stats mises à jour

### Supprimer des statistiques
- **DELETE** `/api/stats/player/{playerId}/game/{gameId}`
  - **Description**: Supprime les stats

---

## 🛍️ Items (`/api/items`)

### Créer un item
- **POST** `/api/items`
  - **Body**: `Item`
  - **Réponse**: Item créé

### Lister tous les items
- **GET** `/api/items`
  - **Réponse**: Liste de tous les items

### Lister les items actifs
- **GET** `/api/items/active`
  - **Réponse**: Liste des items actifs

### Obtenir un item par ID
- **GET** `/api/items/{idItem}`
  - **Réponse**: Détails de l'item

### Obtenir les items par jeu
- **GET** `/api/items/game/{idGame}`
  - **Réponse**: Items du jeu

### Obtenir les items actifs par jeu
- **GET** `/api/items/game/{idGame}/active`
  - **Réponse**: Items actifs du jeu

### Obtenir les items par prix maximum
- **GET** `/api/items/price/{maxPrice}`
  - **Réponse**: Items sous le prix spécifié

### Rechercher des items
- **GET** `/api/items/search`
  - **Params**: `name`
  - **Réponse**: Items correspondants

### Mettre à jour un item
- **PUT** `/api/items/{idItem}`
  - **Body**: `Item`
  - **Réponse**: Item mis à jour

### Activer/Désactiver un item
- **PUT** `/api/items/{idItem}/active`
  - **Params**: `isActive` (Boolean)
  - **Réponse**: Statut de l'item mis à jour

### Supprimer un item
- **DELETE** `/api/items/{idItem}`
  - **Description**: Supprime un item

---

## 🎒 Inventaire (`/api/inventory`)

### Ajouter un item à l'inventaire
- **POST** `/api/inventory`
  - **Params**: `playerId`, `itemId`
  - **Réponse**: Item ajouté

### Obtenir l'inventaire d'un joueur
- **GET** `/api/inventory/player/{playerId}`
  - **Réponse**: Liste des items du joueur

### Vérifier si un joueur possède un item
- **GET** `/api/inventory/player/{playerId}/has/{itemId}`
  - **Réponse**: Boolean

### Retirer un item de l'inventaire
- **DELETE** `/api/inventory/player/{playerId}/item/{itemId}`
  - **Description**: Retire l'item

---

## 🛒 Panier (`/api/cart`)

### Ajouter un item au panier
- **POST** `/api/cart`
  - **Params**: `userId`, `itemId`, `quantity` (optionnel)
  - **Réponse**: Item ajouté au panier

### Obtenir le panier d'un utilisateur
- **GET** `/api/cart/user/{userId}`
  - **Réponse**: Contenu du panier

### Obtenir le nombre total d'items
- **GET** `/api/cart/user/{userId}/total`
  - **Réponse**: Nombre total d'items

### Mettre à jour la quantité
- **PUT** `/api/cart/user/{userId}/item/{itemId}`
  - **Params**: `quantity`
  - **Réponse**: Quantité mise à jour

### Retirer un item du panier
- **DELETE** `/api/cart/user/{userId}/item/{itemId}`
  - **Description**: Retire l'item

### Vider le panier
- **DELETE** `/api/cart/user/{userId}/clear`
  - **Description**: Vide complètement le panier

---

## 👨‍💼 Administration (`/api/admin`)

### Connexion admin
- **POST** `/api/admin/login`
  - **Body**: `{email, password}`
  - **Réponse**: Token d'authentification admin

### Créer un admin
- **POST** `/api/admin`
  - **Body**: `Admin`
  - **Réponse**: Admin créé
  - **Sécurité**: Requiert le rôle SUPER_ADMIN

### Lister tous les admins
- **GET** `/api/admin`
  - **Réponse**: Liste des admins
  - **Sécurité**: Requiert authentification admin

### Supprimer un admin
- **DELETE** `/api/admin/{adminId}`
  - **Sécurité**: Requiert le rôle SUPER_ADMIN

---

## 📝 Notes

### Format de réponse standard
Toutes les réponses suivent le format `ApiResponse`:
```json
{
  "success": true/false,
  "message": "Message descriptif",
  "data": { /* données */ }
}
```

### Codes de statut HTTP
- `200 OK`: Succès
- `201 Created`: Ressource créée
- `400 Bad Request`: Requête invalide
- `401 Unauthorized`: Non authentifié
- `404 Not Found`: Ressource non trouvée
- `500 Internal Server Error`: Erreur serveur

### Headers importants
- `X-Session-UUID`: UUID de session pour les endpoints de session
- `Authorization`: Token JWT pour les endpoints sécurisés (admin)

### CORS
Les endpoints `/api/sessions` et `/api/leaderboard` acceptent les requêtes cross-origin (`@CrossOrigin(origins = "*")`).
