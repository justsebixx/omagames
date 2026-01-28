package com.godot.api.model;

import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDate;

/**
 * entité représentant un jeu dans la base de données
 */
@Entity
@Table(name = "games")
@Data
@NoArgsConstructor
@AllArgsConstructor
public class Game {

    @Id
    @Column(name = "id_games", length = 25)
    private String idGames;

    @Column(name = "g_name", nullable = false, length = 50)
    private String name;

    @Column(name = "g_description", nullable = false, length = 500)
    private String description;

    @Column(name = "g_version", nullable = false, length = 10)
    private String version = "1.0";

    @Column(name = "g_minplayer", nullable = false)
    private Integer minPlayer = 1;

    @Column(name = "g_maxplayer", nullable = false)
    private Integer maxPlayer = 4;

    @Column(name = "g_playable", nullable = false)
    private Boolean playable = true;

    @Column(name = "g_creationdate", nullable = false)
    private LocalDate creationDate;

    @PrePersist
    protected void onCreate() {
        if (creationDate == null) {
            creationDate = LocalDate.now();
        }
        if (version == null) {
            version = "1.0";
        }
        if (minPlayer == null) {
            minPlayer = 1;
        }
        if (maxPlayer == null) {
            maxPlayer = 4;
        }
        if (playable == null) {
            playable = true;
        }
    }
}
