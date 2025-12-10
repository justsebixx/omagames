package com.godot.api.service;

import com.godot.api.exception.ResourceNotFoundException;
import com.godot.api.model.PlayerGameStats;
import com.godot.api.model.PlayerGameStatsId;
import com.godot.api.repository.PlayerGameStatsRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.UUID;

@Service
@RequiredArgsConstructor
public class PlayerGameStatsService {

    private final PlayerGameStatsRepository playerGameStatsRepository;

    @Transactional
    public PlayerGameStats createOrUpdateStats(PlayerGameStats stats) {
        return playerGameStatsRepository.save(stats);
    }

    public List<PlayerGameStats> getStatsByPlayerId(UUID playerId) {
        return playerGameStatsRepository.findByPlayerId(playerId);
    }

    public List<PlayerGameStats> getStatsByGameId(String gameId) {
        return playerGameStatsRepository.findByGameId(gameId);
    }

    public PlayerGameStats getStatsById(UUID playerId, String gameId) {
        PlayerGameStatsId id = new PlayerGameStatsId(playerId, gameId);
        return playerGameStatsRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Statistiques non trouvées pour le joueur " + playerId + " et le jeu " + gameId));
    }

    public List<PlayerGameStats> getLeaderboardByGameId(String gameId) {
        return playerGameStatsRepository.findLeaderboardByGameId(gameId);
    }

    public List<PlayerGameStats> getLeaderboardByWinRate(String gameId) {
        return playerGameStatsRepository.findLeaderboardByWinRateForGame(gameId);
    }

    @Transactional
    public PlayerGameStats recordGamePlayed(UUID playerId, String gameId, Boolean won, Long secondsPlayed) {
        PlayerGameStatsId id = new PlayerGameStatsId(playerId, gameId);
        PlayerGameStats stats = playerGameStatsRepository.findById(id)
                .orElseGet(() -> {
                    PlayerGameStats newStats = new PlayerGameStats();
                    newStats.setPlayerId(playerId);
                    newStats.setGameId(gameId);
                    newStats.setGamePlayed(0);
                    newStats.setWins(0);
                    newStats.setLosses(0);
                    newStats.setTimePlayed(0); 
                    return newStats;
                });

        stats.setGamePlayed(stats.getGamePlayed() + 1);

        if (Boolean.TRUE.equals(won)) {
            stats.setWins(stats.getWins() + 1);
        } else {
            stats.setLosses(stats.getLosses() + 1);
        }

        if (secondsPlayed != null && secondsPlayed > 0) {
            int current = stats.getTimePlayed() != null ? stats.getTimePlayed() : 0;
            stats.setTimePlayed(current + secondsPlayed.intValue());
        }

        return playerGameStatsRepository.save(stats);
    }

    @Transactional
    public void deleteStats(UUID playerId, String gameId) {
        PlayerGameStatsId id = new PlayerGameStatsId(playerId, gameId);
        if (!playerGameStatsRepository.existsById(id)) {
            throw new ResourceNotFoundException("Statistiques non trouvées");
        }
        playerGameStatsRepository.deleteById(id);
    }
}