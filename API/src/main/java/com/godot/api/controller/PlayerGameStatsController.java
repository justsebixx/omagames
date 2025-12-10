package com.godot.api.controller;

import com.godot.api.dto.ApiResponse;
import com.godot.api.model.PlayerGameStats;
import com.godot.api.service.PlayerGameStatsService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/stats")
@RequiredArgsConstructor
public class PlayerGameStatsController {

    private final PlayerGameStatsService playerGameStatsService;

    @PostMapping
    public ResponseEntity<ApiResponse<PlayerGameStats>> createOrUpdateStats(@RequestBody PlayerGameStats stats) {
        try {
            PlayerGameStats saved = playerGameStatsService.createOrUpdateStats(stats);
            return ResponseEntity.ok(ApiResponse.success("Statistiques enregistrées", saved));
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.BAD_REQUEST)
                    .body(ApiResponse.error(e.getMessage()));
        }
    }

    @GetMapping("/player/{playerId}")
    public ResponseEntity<ApiResponse<List<PlayerGameStats>>> getStatsByPlayerId(@PathVariable UUID playerId) {
        List<PlayerGameStats> stats = playerGameStatsService.getStatsByPlayerId(playerId);
        return ResponseEntity.ok(ApiResponse.success(stats));
    }

    @GetMapping("/game/{gameId}")
    public ResponseEntity<ApiResponse<List<PlayerGameStats>>> getStatsByGameId(@PathVariable String gameId) {
        List<PlayerGameStats> stats = playerGameStatsService.getStatsByGameId(gameId);
        return ResponseEntity.ok(ApiResponse.success(stats));
    }

    @GetMapping("/player/{playerId}/game/{gameId}")
    public ResponseEntity<ApiResponse<PlayerGameStats>> getStats(
            @PathVariable UUID playerId,
            @PathVariable String gameId) {
        try {
            PlayerGameStats stats = playerGameStatsService.getStatsById(playerId, gameId);
            return ResponseEntity.ok(ApiResponse.success(stats));
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body(ApiResponse.error(e.getMessage()));
        }
    }

    @GetMapping("/leaderboard/{gameId}")
    public ResponseEntity<ApiResponse<List<PlayerGameStats>>> getLeaderboard(@PathVariable String gameId) {
        List<PlayerGameStats> leaderboard = playerGameStatsService.getLeaderboardByGameId(gameId);
        return ResponseEntity.ok(ApiResponse.success(leaderboard));
    }

    @GetMapping("/leaderboard/{gameId}/winrate")
    public ResponseEntity<ApiResponse<List<PlayerGameStats>>> getLeaderboardByWinRate(@PathVariable String gameId) {
        List<PlayerGameStats> leaderboard = playerGameStatsService.getLeaderboardByWinRate(gameId);
        return ResponseEntity.ok(ApiResponse.success(leaderboard));
    }

    @PostMapping("/record")
    public ResponseEntity<ApiResponse<PlayerGameStats>> recordGamePlayed(
            @RequestParam UUID playerId,
            @RequestParam String gameId,
            @RequestParam Boolean won,
            @RequestParam(required = false) Long secondsPlayed) {
        try {
            PlayerGameStats stats = playerGameStatsService.recordGamePlayed(playerId, gameId, won, secondsPlayed);
            return ResponseEntity.ok(ApiResponse.success("Partie enregistrée", stats));
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.BAD_REQUEST)
                    .body(ApiResponse.error(e.getMessage()));
        }
    }

    @DeleteMapping("/player/{playerId}/game/{gameId}")
    public ResponseEntity<ApiResponse<Void>> deleteStats(
            @PathVariable UUID playerId,
            @PathVariable String gameId) {
        try {
            playerGameStatsService.deleteStats(playerId, gameId);
            return ResponseEntity.ok(ApiResponse.success("Statistiques supprimées", null));
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body(ApiResponse.error(e.getMessage()));
        }
    }
}