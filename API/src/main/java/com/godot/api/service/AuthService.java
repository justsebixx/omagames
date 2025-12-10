package com.godot.api.service;

import com.godot.api.dto.AuthResponse;
import com.godot.api.dto.LoginRequest;
import com.godot.api.dto.RegisterRequest;
import com.godot.api.exception.DuplicateResourceException;
import com.godot.api.exception.InvalidCredentialsException;
import com.godot.api.exception.ResourceNotFoundException;
import com.godot.api.model.Admin;
import com.godot.api.model.Utilisateur;
import com.godot.api.repository.AdminRepository;
import com.godot.api.repository.UtilisateurRepository;
import com.godot.api.security.JwtUtil;
import lombok.RequiredArgsConstructor;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.UUID;

/**
 * service pour l'authentification (login/inscription)
 */
@Service
@RequiredArgsConstructor
public class AuthService {

    private final UtilisateurRepository utilisateurRepository;
    private final AdminRepository adminRepository;
    private final PasswordEncoder passwordEncoder;
    private final JwtUtil jwtUtil;

    @Transactional
    public AuthResponse register(RegisterRequest request) {
        if (utilisateurRepository.existsByEmail(request.getEmail())) {
            throw new DuplicateResourceException("Cet email est déjà utilisé");
        }

        if (request.getPhone() != null && utilisateurRepository.existsByPhone(request.getPhone())) {
            throw new DuplicateResourceException("Ce numéro de téléphone est déjà utilisé");
        }

        if (request.getPassword() == null || request.getPassword().length() < 6) {
            throw new InvalidCredentialsException("Le mot de passe doit contenir au moins 6 caractères");
        }

        Utilisateur utilisateur = new Utilisateur();
        utilisateur.setUserId(UUID.randomUUID());
        utilisateur.setEmail(request.getEmail());
        utilisateur.setPassword(passwordEncoder.encode(request.getPassword()));
        utilisateur.setFirstName(request.getFirstName());
        utilisateur.setLastName(request.getLastName());
        utilisateur.setBirthDate(request.getBirthDate() != null ? request.getBirthDate() : LocalDate.of(2000, 1, 1));
        utilisateur.setPhone(request.getPhone());
        utilisateur.setLocation(request.getLocation() != null ? request.getLocation() : "FR");
        utilisateur.setAvatar(request.getAvatar());
        utilisateur.setIsVerified(false);
        utilisateur.setVerificationMailSent(false);
        utilisateur.setCreationDate(LocalDate.now());
        utilisateur.setModificationDate(LocalDate.now());

        Utilisateur saved = utilisateurRepository.save(utilisateur);
        
        String token = jwtUtil.generateToken(saved);
        
        return AuthResponse.fromUtilisateur(saved, token);
    }

    public AuthResponse login(LoginRequest request) {
        Utilisateur utilisateur = utilisateurRepository.findByEmail(request.getEmail())
                .orElseThrow(() -> new InvalidCredentialsException("Email ou mot de passe incorrect"));

        if (!passwordEncoder.matches(request.getPassword(), utilisateur.getPassword())) {
            throw new InvalidCredentialsException("Email ou mot de passe incorrect");
        }

        String token = jwtUtil.generateToken(utilisateur);
        
        return AuthResponse.fromUtilisateur(utilisateur, token);
    }

    @Transactional
    public void changePassword(UUID userId, String oldPassword, String newPassword) {
        Utilisateur utilisateur = utilisateurRepository.findById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("Utilisateur non trouvé"));

        if (!passwordEncoder.matches(oldPassword, utilisateur.getPassword())) {
            throw new InvalidCredentialsException("Ancien mot de passe incorrect");
        }

        if (newPassword == null || newPassword.length() < 6) {
            throw new IllegalArgumentException("Le nouveau mot de passe doit contenir au moins 6 caractères");
        }

        utilisateur.setPassword(passwordEncoder.encode(newPassword));
        utilisateurRepository.save(utilisateur);
    }

    @Transactional
    public AuthResponse loginAdmin(LoginRequest request) {
        Admin admin = adminRepository.findByEmail(request.getEmail())
                .orElseThrow(() -> new InvalidCredentialsException("Email ou mot de passe incorrect"));

        if (!admin.getIsActive()) {
            throw new InvalidCredentialsException("Compte administrateur désactivé");
        }

        if (!passwordEncoder.matches(request.getPassword(), admin.getPassword())) {
            throw new InvalidCredentialsException("Email ou mot de passe incorrect");
        }

        // Mettre à jour la dernière connexion
        admin.setLastLogin(LocalDateTime.now());
        adminRepository.save(admin);

        String token = jwtUtil.generateAdminToken(admin);
        
        return AuthResponse.fromAdmin(admin, token);
    }
}
