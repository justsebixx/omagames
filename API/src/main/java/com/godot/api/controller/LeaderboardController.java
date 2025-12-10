package com.godot.api.controller;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.data.redis.core.RedisTemplate;
import org.springframework.data.redis.core.ZSetOperations;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.time.LocalDate;
import java.time.temporal.WeekFields;
import java.util.*;

@RestController
@RequestMapping("/api/leaderboard")
@CrossOrigin(origins = "*")
public class LeaderboardController {

    private static final String LEADERBOARD_PREFIX = "leaderboard:";
    private static final String DAILY_SUFFIX = ":daily:";
    private static final String WEEKLY_SUFFIX = ":weekly:";
    private static final String SUCCESS_KEY = "success";
    private static final String MESSAGE_KEY = "message";
    private static final String ERROR_PREFIX = "Erreur: ";
    private static final String PLAYER_ID_KEY = "playerId";
    private static final String SCORE_KEY = "score";
    private static final String RANK_KEY = "rank";

    private final RedisTemplate<String, Object> redisTemplate;

    public LeaderboardController(RedisTemplate<String, Object> redisTemplate) {
        this.redisTemplate = redisTemplate;
    }

    @PutMapping("/{gameId}/player/{playerId}/score")
    public ResponseEntity<Map<String, Object>> updateScore(
            @PathVariable Integer gameId,
            @PathVariable String playerId,
            @RequestParam Integer score
    ) {
        try {
            String key = LEADERBOARD_PREFIX + gameId;
            redisTemplate.opsForZSet().add(key, playerId, score);

            String dailyKey = LEADERBOARD_PREFIX + gameId + DAILY_SUFFIX + LocalDate.now();
            redisTemplate.opsForZSet().add(dailyKey, playerId, score);

            int weekNumber = LocalDate.now().get(WeekFields.ISO.weekOfWeekBasedYear());
            String weeklyKey = LEADERBOARD_PREFIX + gameId + WEEKLY_SUFFIX + weekNumber;
            redisTemplate.opsForZSet().add(weeklyKey, playerId, score);

            return ResponseEntity.ok(Map.of(
                    SUCCESS_KEY, true,
                    MESSAGE_KEY, "Score mis à jour"
            ));
        } catch (Exception e) {
            return ResponseEntity.status(500).body(Map.of(
                    SUCCESS_KEY, false,
                    MESSAGE_KEY, ERROR_PREFIX + e.getMessage()
            ));
        }
    }

    @PutMapping("/{gameId}/player/{playerId}/increment")
    public ResponseEntity<Map<String, Object>> incrementScore(
            @PathVariable Integer gameId,
            @PathVariable String playerId,
            @RequestParam Integer increment
    ) {
        try {
            String key = LEADERBOARD_PREFIX + gameId;
            redisTemplate.opsForZSet().incrementScore(key, playerId, increment);

            return ResponseEntity.ok(Map.of(
                    SUCCESS_KEY, true,
                    MESSAGE_KEY, "Score incrémenté de " + increment
            ));
        } catch (Exception e) {
            return ResponseEntity.status(500).body(Map.of(
                    SUCCESS_KEY, false,
                    MESSAGE_KEY, ERROR_PREFIX + e.getMessage()
            ));
        }
    }

    @GetMapping("/{gameId}/top")
    public ResponseEntity<Map<String, Object>> getTopPlayers(
            @PathVariable Integer gameId,
            @RequestParam(defaultValue = "10") Integer limit
    ) {
        try {
            String key = LEADERBOARD_PREFIX + gameId;
            Set<ZSetOperations.TypedTuple<Object>> results =
                    redisTemplate.opsForZSet().reverseRangeWithScores(key, 0, (long) limit - 1);

            List<Map<String, Object>> leaderboard = convertToLeaderboard(results);

            return ResponseEntity.ok(Map.of(
                    SUCCESS_KEY, true,
                    MESSAGE_KEY, "Top " + limit + " joueurs",
                    "data", leaderboard
            ));
        } catch (Exception e) {
            return ResponseEntity.status(500).body(Map.of(
                    SUCCESS_KEY, false,
                    MESSAGE_KEY, ERROR_PREFIX + e.getMessage()
            ));
        }
    }

    @GetMapping("/{gameId}/player/{playerId}/rank")
    public ResponseEntity<Map<String, Object>> getPlayerRank(
            @PathVariable Integer gameId,
            @PathVariable String playerId
    ) {
        try {
            String key = LEADERBOARD_PREFIX + gameId;
            Long rank = redisTemplate.opsForZSet().reverseRank(key, playerId);

            return ResponseEntity.ok(Map.of(
                    SUCCESS_KEY, true,
                    MESSAGE_KEY, "Rang du joueur",
                    "data", Map.of(RANK_KEY, rank != null ? rank + 1 : -1)
            ));
        } catch (Exception e) {
            return ResponseEntity.status(500).body(Map.of(
                    SUCCESS_KEY, false,
                    MESSAGE_KEY, ERROR_PREFIX + e.getMessage()
            ));
        }
    }

    @GetMapping("/{gameId}/player/{playerId}/score")
    public ResponseEntity<Map<String, Object>> getPlayerScore(
            @PathVariable Integer gameId,
            @PathVariable String playerId
    ) {
        try {
            String key = LEADERBOARD_PREFIX + gameId;
            Double score = redisTemplate.opsForZSet().score(key, playerId);

            return ResponseEntity.ok(Map.of(
                    SUCCESS_KEY, true,
                    MESSAGE_KEY, "Score du joueur",
                    "data", Map.of(SCORE_KEY, score != null ? score.intValue() : 0)
            ));
        } catch (Exception e) {
            return ResponseEntity.status(500).body(Map.of(
                    SUCCESS_KEY, false,
                    MESSAGE_KEY, ERROR_PREFIX + e.getMessage()
            ));
        }
    }

    @GetMapping("/{gameId}/daily/top")
    public ResponseEntity<Map<String, Object>> getDailyTop(
            @PathVariable Integer gameId,
            @RequestParam(defaultValue = "10") Integer limit
    ) {
        try {
            String key = LEADERBOARD_PREFIX + gameId + DAILY_SUFFIX + LocalDate.now();
            Set<ZSetOperations.TypedTuple<Object>> results =
                    redisTemplate.opsForZSet().reverseRangeWithScores(key, 0, (long) limit - 1);

            List<Map<String, Object>> leaderboard = convertToLeaderboard(results);

            return ResponseEntity.ok(Map.of(
                    SUCCESS_KEY, true,
                    MESSAGE_KEY, "Top journalier",
                    "data", leaderboard
            ));
        } catch (Exception e) {
            return ResponseEntity.status(500).body(Map.of(
                    SUCCESS_KEY, false,
                    MESSAGE_KEY, ERROR_PREFIX + e.getMessage()
            ));
        }
    }

    @GetMapping("/{gameId}/weekly/top")
    public ResponseEntity<Map<String, Object>> getWeeklyTop(
            @PathVariable Integer gameId,
            @RequestParam(defaultValue = "10") Integer limit
    ) {
        try {
            int weekNumber = LocalDate.now().get(WeekFields.ISO.weekOfWeekBasedYear());
            String key = LEADERBOARD_PREFIX + gameId + WEEKLY_SUFFIX + weekNumber;

            Set<ZSetOperations.TypedTuple<Object>> results =
                    redisTemplate.opsForZSet().reverseRangeWithScores(key, 0, limit - 1);

            List<Map<String, Object>> leaderboard = convertToLeaderboard(results);

            return ResponseEntity.ok(Map.of(
                    SUCCESS_KEY, true,
                    MESSAGE_KEY, "Top hebdomadaire",
                    "data", leaderboard
            ));
        } catch (Exception e) {
            return ResponseEntity.status(500).body(Map.of(
                    SUCCESS_KEY, false,
                    MESSAGE_KEY, ERROR_PREFIX + e.getMessage()
            ));
        }
    }

    @DeleteMapping("/{gameId}/player/{playerId}")
    public ResponseEntity<Map<String, Object>> removePlayer(
            @PathVariable Integer gameId,
            @PathVariable String playerId
    ) {
        try {
            String key = LEADERBOARD_PREFIX + gameId;
            redisTemplate.opsForZSet().remove(key, playerId);

            return ResponseEntity.ok(Map.of(
                    SUCCESS_KEY, true,
                    MESSAGE_KEY, "Joueur retiré du leaderboard"
            ));
        } catch (Exception e) {
            return ResponseEntity.status(500).body(Map.of(
                    SUCCESS_KEY, false,
                    MESSAGE_KEY, ERROR_PREFIX + e.getMessage()
            ));
        }
    }
    
    @GetMapping("/{gameId}/total")
    public ResponseEntity<Map<String, Object>> getTotalPlayers(@PathVariable Integer gameId) {
        try {
            String key = LEADERBOARD_PREFIX + gameId;
            Long count = redisTemplate.opsForZSet().size(key);

            return ResponseEntity.ok(Map.of(
                    SUCCESS_KEY, true,
                    MESSAGE_KEY, "Nombre total de joueurs",
                    "data", count != null ? count : 0
            ));
        } catch (Exception e) {
            return ResponseEntity.status(500).body(Map.of(
                    SUCCESS_KEY, false,
                    MESSAGE_KEY, ERROR_PREFIX + e.getMessage()
            ));
        }
    }

    private List<Map<String, Object>> convertToLeaderboard(Set<ZSetOperations.TypedTuple<Object>> results) {
        List<Map<String, Object>> leaderboard = new ArrayList<>();
        if (results != null) {
            int rank = 1;
            for (ZSetOperations.TypedTuple<Object> tuple : results) {
                Map<String, Object> entry = new HashMap<>();
                entry.put(RANK_KEY, rank++);
                entry.put(PLAYER_ID_KEY, tuple.getValue());
                Double score = tuple.getScore();
                entry.put(SCORE_KEY, score != null ? score.intValue() : 0);
                leaderboard.add(entry);
            }
        }
        return leaderboard;
    }
}