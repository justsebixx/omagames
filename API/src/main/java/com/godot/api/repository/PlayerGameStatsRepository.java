package com.godot.api.repository;

import com.godot.api.model.PlayerGameStats;
import com.godot.api.model.PlayerGameStatsId;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.UUID;

@Repository
public interface PlayerGameStatsRepository extends JpaRepository<PlayerGameStats, PlayerGameStatsId> {
    
    List<PlayerGameStats> findByPlayerId(UUID playerId);
    
    List<PlayerGameStats> findByGameId(String gameId);
    
    @Query("SELECT pgs FROM PlayerGameStats pgs WHERE pgs.gameId = :gameId ORDER BY pgs.wins DESC")
    List<PlayerGameStats> findLeaderboardByGameId(@Param("gameId") String gameId);
    
    @Query("SELECT pgs FROM PlayerGameStats pgs WHERE pgs.gameId = :gameId ORDER BY (CAST(pgs.wins AS double) / NULLIF(pgs.gamePlayed, 0)) DESC")
    List<PlayerGameStats> findLeaderboardByWinRateForGame(@Param("gameId") String gameId);
}
