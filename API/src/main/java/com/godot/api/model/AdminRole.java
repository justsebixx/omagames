package com.godot.api.model;

public enum AdminRole {
    SUPER_ADMIN, // peut créer/supprimer d'autres admins
    MANAGER,     // peut gérer les jeux et items
    MODERATOR    // peut gérer les joueurs
}