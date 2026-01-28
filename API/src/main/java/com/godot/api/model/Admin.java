package com.godot.api.model;

import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;
import java.util.UUID;

@Entity
@Table(name = "admins")
@Data
@NoArgsConstructor
@AllArgsConstructor
public class Admin {

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    @Column(name = "admin_id")
    private UUID adminId;

    @Column(name = "a_firstname", nullable = false)
    private String firstName;

    @Column(name = "a_lastname", nullable = false)
    private String lastName;

    @Column(name = "a_email", nullable = false, unique = true)
    private String email;

    @Column(name = "a_pass", nullable = false)
    private String password;

    @Enumerated(EnumType.STRING)
    @Column(name = "a_role", nullable = false)
    private AdminRole role;

    @Column(name = "a_creationdate", nullable = false, updatable = false)
    private LocalDateTime creationDate;

    @Column(name = "a_lastlogin")
    private LocalDateTime lastLogin;

    @Column(name = "a_is_active", nullable = false)
    private Boolean isActive = true;

    @PrePersist
    protected void onCreate() {
        if (creationDate == null) {
            creationDate = LocalDateTime.now();
        }
        if (isActive == null) {
            isActive = true;
        }
    }
}