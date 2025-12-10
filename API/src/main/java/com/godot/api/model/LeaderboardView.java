package com.godot.api.model;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.Data;
import org.hibernate.annotations.Immutable;

import java.math.BigDecimal;
import java.util.UUID;

@Entity
@Data
@Immutable
@Table(name = "v_leaderboard_global")
public class LeaderboardView {

    @Id
    @Column(name = "id")
    private Long id;

    @Column(name = "player_id")
    private UUID playerId;

    @Column(name = "username")
    private String username;

    @Column(name = "usertag")
    private String usertag;

    @Column(name = "game_id")
    private String gameId;

    @Column(name = "games_played")
    private Integer gamesPlayed;

    @Column(name = "wins")
    private Integer wins;

    @Column(name = "losses")
    private Integer losses;

    @Column(name = "time_played")
    private Integer timePlayed;

    @Column(name = "win_rate")
    private BigDecimal winRate;

    @Column(name = "rank_position")
    private Long rankPosition;
}