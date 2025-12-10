package com.godot.api.dto;

import com.godot.api.model.Admin;
import com.godot.api.model.Utilisateur;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.UUID;

/**
 * DTO pour la réponse d'authentification
 */
@Data
@NoArgsConstructor
@AllArgsConstructor
public class AuthResponse {
    private UUID userId;
    private String email;
    private String firstName;
    private String lastName;
    private String token;
    private boolean isVerified;
    private String role; // "USER" ou "ADMIN"
    private String adminRole; // null pour USER, "SUPER_ADMIN", "MANAGER", "MODERATOR" pour ADMIN
    
    public static AuthResponse fromUtilisateur(Utilisateur utilisateur, String token) {
        AuthResponse response = new AuthResponse();
        response.setUserId(utilisateur.getUserId());
        response.setEmail(utilisateur.getEmail());
        response.setFirstName(utilisateur.getFirstName());
        response.setLastName(utilisateur.getLastName());
        response.setToken(token);
        response.setVerified(utilisateur.getIsVerified());
        response.setRole("USER");
        response.setAdminRole(null);
        return response;
    }

    public static AuthResponse fromAdmin(Admin admin, String token) {
        AuthResponse response = new AuthResponse();
        response.setUserId(admin.getAdminId());
        response.setEmail(admin.getEmail());
        response.setFirstName(admin.getFirstName());
        response.setLastName(admin.getLastName());
        response.setToken(token);
        response.setVerified(true);
        response.setRole("ADMIN");
        response.setAdminRole(admin.getRole().name());
        return response;
    }
}
