package com.godot.api.model;

import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDate;
import java.util.UUID;

/**
 * entité représentant un joueur dans la base de données
 */
@Entity
@Table(name = "player")
@Data
@NoArgsConstructor
@AllArgsConstructor
public class PlayerEntity {

    @Id
    @Column(name = "player_id", length = 36)
    private UUID playerId;

    @Column(name = "p_user_id", nullable = false, unique = true, length = 36)
    private UUID userId;

    @Column(name = "p_username", nullable = false, unique = true, length = 15)
    private String username;

    @Column(name = "p_usertag", nullable = false, unique = true, length = 20)
    private String userTag;

    @Column(name = "p_creationdate", nullable = false)
    private LocalDate creationDate;

    @Column(name = "p_lastconnection", nullable = false)
    private LocalDate lastConnection;

    @Column(name = "p_ingame", nullable = false)
    private Boolean inGame = false;

    @Column(name = "p_total_points")
    private Integer totalPoints = 0;

    @Column(name = "p_total_score")
    private Integer totalScore = 0;

    @PrePersist
    protected void onCreate() {
        if (creationDate == null) {
            creationDate = LocalDate.now();
        }
        if (lastConnection == null) {
            lastConnection = LocalDate.now();
        }
        if (inGame == null) {
            inGame = false;
        }
    }

    @PreUpdate
    protected void onUpdate() {
        lastConnection = LocalDate.now();
    }
}
