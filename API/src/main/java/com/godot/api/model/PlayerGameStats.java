package com.godot.api.model;

import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.Duration;
import java.util.UUID;

/**
 * entité représentant les statistiques d'un joueur pour un jeu
 */
@Entity
@Table(name = "playergamestats")
@Data
@NoArgsConstructor
@AllArgsConstructor
@IdClass(PlayerGameStatsId.class)
public class PlayerGameStats {

    @Id
    @Column(name = "pgs_player_id", length = 25)
    private UUID playerId;

    @Id
    @Column(name = "pgs_game_id", length = 25)
    private String gameId;

    @Column(name = "pgs_timeplayed")
    private Integer timePlayed;

    @Column(name = "pgs_gameplayed", nullable = false)
    private Integer gamePlayed = 0;

    @Column(name = "pgs_win", nullable = false)
    private Integer wins = 0;

    @Column(name = "pgs_lose", nullable = false)
    private Integer losses = 0;

    @PrePersist
    protected void onCreate() {if (timePlayed == null) {
        timePlayed = 0;
    }
        if (gamePlayed == null) {
            gamePlayed = 0;
        }
        if (wins == null) {
            wins = 0;
        }
        if (losses == null) {
            losses = 0;
        }
    }
}
