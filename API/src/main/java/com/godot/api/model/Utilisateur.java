package com.godot.api.model;

import com.fasterxml.jackson.annotation.JsonIgnore;
import com.fasterxml.jackson.annotation.JsonProperty;
import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDate;
import java.util.UUID;

/**
 * Entité représentant un utilisateur dans la base de données
 */
@Entity
@Table(name = "utilisateurs")
@Data
@NoArgsConstructor
@AllArgsConstructor
public class Utilisateur {

    @Id
    @Column(name = "user_id", length = 25)
    private UUID userId;

    @Column(name = "u_creationdate", nullable = false)
    private LocalDate creationDate;

    @Column(name = "u_firstname", nullable = false, length = 30)
    private String firstName;

    @Column(name = "u_lastname", nullable = false, length = 45)
    private String lastName;

    @Column(name = "u_birthdate", nullable = false)
    private LocalDate birthDate;

    @Column(name = "u_email", nullable = false, unique = true, length = 70)
    private String email;

    @Column(name = "u_modificationdate", nullable = false)
    private LocalDate modificationDate;

    @Column(name = "u_phone", unique = true, length = 15)
    private String phone;

    @JsonProperty(access = JsonProperty.Access.WRITE_ONLY)
    @Column(name = "u_pass", nullable = false, length = 255)
    private String password;

    @Column(name = "u_location", nullable = false, length = 2)
    private String location;

    @JsonIgnore
    @Column(name = "u_avatar", columnDefinition = "bytea")
    private byte[] avatar;

    @Column(name = "u_avatar_content_type", length = 255)
    private String avatarContentType;

    @Column(name = "u_isverified", nullable = false)
    private Boolean isVerified = false;

    @Column(name = "u_verificationmailsent")
    private Boolean verificationMailSent;

    @PrePersist
    protected void onCreate() {
        if (creationDate == null) {
            creationDate = LocalDate.now();
        }
        if (modificationDate == null) {
            modificationDate = LocalDate.now();
        }
        if (birthDate == null) {
            birthDate = LocalDate.of(2000, 1, 1);
        }
        if (isVerified == null) {
            isVerified = false;
        }
    }

    @PreUpdate
    protected void onUpdate() {
        modificationDate = LocalDate.now();
    }
}
