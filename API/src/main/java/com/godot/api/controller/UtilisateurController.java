package com.godot.api.controller;

import com.godot.api.dto.ApiResponse;
import com.godot.api.model.Utilisateur;
import com.godot.api.model.UserAddress;
import com.godot.api.service.UtilisateurService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;

import java.util.List;
import java.util.UUID;

/**
 * Contrôleur REST pour la gestion des utilisateurs
 */
@RestController
@RequestMapping("/api/utilisateurs")
@RequiredArgsConstructor
public class UtilisateurController {

    private final UtilisateurService utilisateurService;

    @PostMapping
    public ResponseEntity<ApiResponse<Utilisateur>> createUtilisateur(@RequestBody Utilisateur utilisateur) {
        try {
            Utilisateur created = utilisateurService.createUtilisateur(utilisateur);
            return ResponseEntity.status(HttpStatus.CREATED)
                    .body(ApiResponse.success("Utilisateur créé", created));
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.BAD_REQUEST)
                    .body(ApiResponse.error(e.getMessage()));
        }
    }

    @GetMapping
    public ResponseEntity<ApiResponse<List<Utilisateur>>> getAllUtilisateurs() {
        List<Utilisateur> utilisateurs = utilisateurService.getAllUtilisateurs();
        return ResponseEntity.ok(ApiResponse.success(utilisateurs));
    }

    @GetMapping("/{userId}")
    public ResponseEntity<ApiResponse<Utilisateur>> getUtilisateurById(@PathVariable UUID userId) {
        try {
            Utilisateur utilisateur = utilisateurService.getUtilisateurById(userId);
            return ResponseEntity.ok(ApiResponse.success(utilisateur));
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body(ApiResponse.error(e.getMessage()));
        }
    }

    @GetMapping("/email/{email}")
    public ResponseEntity<ApiResponse<Utilisateur>> getUtilisateurByEmail(@PathVariable String email) {
        try {
            Utilisateur utilisateur = utilisateurService.getUtilisateurByEmail(email);
            return ResponseEntity.ok(ApiResponse.success(utilisateur));
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body(ApiResponse.error(e.getMessage()));
        }
    }

    @PutMapping("/{userId}")
    public ResponseEntity<ApiResponse<Utilisateur>> updateUtilisateur(
            @PathVariable UUID userId,
            @RequestBody Utilisateur utilisateur) {
        try {
            Utilisateur updated = utilisateurService.updateUtilisateur(userId, utilisateur);
            return ResponseEntity.ok(ApiResponse.success("Utilisateur mis à jour", updated));
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.BAD_REQUEST)
                    .body(ApiResponse.error(e.getMessage()));
        }
    }

    @PutMapping("/{userId}/verify")
    public ResponseEntity<ApiResponse<Utilisateur>> verifyUtilisateur(@PathVariable UUID userId) {
        try {
            Utilisateur verified = utilisateurService.verifyUtilisateur(userId);
            return ResponseEntity.ok(ApiResponse.success("Utilisateur vérifié", verified));
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body(ApiResponse.error(e.getMessage()));
        }
    }

    @DeleteMapping("/{userId}")
    public ResponseEntity<ApiResponse<Void>> deleteUtilisateur(@PathVariable UUID userId) {
        try {
            utilisateurService.deleteUtilisateur(userId);
            return ResponseEntity.ok(ApiResponse.success("Utilisateur supprimé", null));
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body(ApiResponse.error(e.getMessage()));
        }
    }

    @PostMapping("/{userId}/address")
    public ResponseEntity<ApiResponse<UserAddress>> createOrUpdateAddress(
            @PathVariable UUID userId,
            @RequestBody UserAddress address) {
        try {
            UserAddress savedAddress = utilisateurService.createOrUpdateAddress(userId, address);
            return ResponseEntity.ok(ApiResponse.success("Adresse enregistrée", savedAddress));
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.BAD_REQUEST)
                    .body(ApiResponse.error(e.getMessage()));
        }
    }

    @GetMapping("/{userId}/address")
    public ResponseEntity<ApiResponse<UserAddress>> getAddress(@PathVariable UUID userId) {
        UserAddress address = utilisateurService.getAddressByUserId(userId);
        if (address != null) {
            return ResponseEntity.ok(ApiResponse.success(address));
        } else {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body(ApiResponse.error("Adresse non trouvée"));
        }
    }

    @PostMapping(value = "/{userId}/avatar", consumes = "multipart/form-data")
    public ResponseEntity<ApiResponse<String>> uploadAvatar(
            @PathVariable UUID userId,
            @RequestPart("file") MultipartFile file) {
        try {
            if (file.isEmpty()) {
                return ResponseEntity.status(HttpStatus.BAD_REQUEST)
                        .body(ApiResponse.error("Le fichier est vide"));
            }

            String contentType = file.getContentType();
            if (contentType == null || !contentType.startsWith("image/")) {
                return ResponseEntity.status(HttpStatus.BAD_REQUEST)
                        .body(ApiResponse.error("Le fichier doit être une image"));
            }

            utilisateurService.updateAvatar(userId, file.getBytes(), contentType);
            return ResponseEntity.ok(ApiResponse.success("Avatar mis à jour", null));
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.BAD_REQUEST)
                    .body(ApiResponse.error(e.getMessage()));
        }
    }

    @GetMapping("/{userId}/avatar")
    public ResponseEntity<byte[]> getAvatar(@PathVariable UUID userId) {
        try {
            Utilisateur utilisateur = utilisateurService.getUtilisateurById(userId);
            if (utilisateur.getAvatar() == null || utilisateur.getAvatar().length == 0) {
                return ResponseEntity.notFound().build();
            }

            HttpHeaders headers = new HttpHeaders();
            headers.setContentType(MediaType.parseMediaType(
                    utilisateur.getAvatarContentType() != null
                            ? utilisateur.getAvatarContentType()
                            : "image/png"));
            headers.setContentLength(utilisateur.getAvatar().length);

            return new ResponseEntity<>(utilisateur.getAvatar(), headers, HttpStatus.OK);
        } catch (Exception e) {
            return ResponseEntity.notFound().build();
        }
    }
}
