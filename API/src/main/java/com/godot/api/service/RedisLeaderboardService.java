package com.godot.api.service;

import lombok.RequiredArgsConstructor;
import org.springframework.data.redis.core.RedisTemplate;
import org.springframework.data.redis.core.ZSetOperations;
import org.springframework.stereotype.Service;

import java.util.*;

@Service
@RequiredArgsConstructor
public class RedisLeaderboardService {

    private final RedisTemplate<String, Object> redisTemplate;
    
    private static final String LEADERBOARD_PREFIX = "leaderboard:";
    private static final String DAILY_LEADERBOARD_PREFIX = "leaderboard:daily:";
    private static final String WEEKLY_LEADERBOARD_PREFIX = "leaderboard:weekly:";

    public void updateScore(String gameId, String playerId, double score) {
        String key = LEADERBOARD_PREFIX + gameId;
        redisTemplate.opsForZSet().add(key, playerId, score);
    }

    public void incrementScore(String gameId, String playerId, double increment) {
        String key = LEADERBOARD_PREFIX + gameId;
        redisTemplate.opsForZSet().incrementScore(key, playerId, increment);
    }

    public List<Map<String, Object>> getTopPlayers(String gameId, int limit) {
        String key = LEADERBOARD_PREFIX + gameId;
        Set<ZSetOperations.TypedTuple<Object>> topPlayers = 
            redisTemplate.opsForZSet().reverseRangeWithScores(key, 0, (long) limit - 1);
        
        return convertToList(topPlayers);
    }

    public Long getPlayerRank(String gameId, String playerId) {
        String key = LEADERBOARD_PREFIX + gameId;
        Long rank = redisTemplate.opsForZSet().reverseRank(key, playerId);
        return rank != null ? rank + 1 : null; // +1 pour commencer à 1 au lieu de 0
    }

    public Double getPlayerScore(String gameId, String playerId) {
        String key = LEADERBOARD_PREFIX + gameId;
        return redisTemplate.opsForZSet().score(key, playerId);
    }

    public List<Map<String, Object>> getPlayersAround(String gameId, String playerId, int range) {
        String key = LEADERBOARD_PREFIX + gameId;
        Long rank = redisTemplate.opsForZSet().reverseRank(key, playerId);
        
        if (rank == null) return new ArrayList<>();
        
        long start = Math.max(0, rank - range);
        long end = rank + range;
        
        Set<ZSetOperations.TypedTuple<Object>> players = 
            redisTemplate.opsForZSet().reverseRangeWithScores(key, start, end);
        
        return convertToList(players);
    }

    public void removePlayer(String gameId, String playerId) {
        String key = LEADERBOARD_PREFIX + gameId;
        redisTemplate.opsForZSet().remove(key, playerId);
    }

    public Long getTotalPlayers(String gameId) {
        String key = LEADERBOARD_PREFIX + gameId;
        return redisTemplate.opsForZSet().size(key);
    }

    public void resetLeaderboard(String gameId) {
        String key = LEADERBOARD_PREFIX + gameId;
        redisTemplate.delete(key);
    }

    public void updateDailyScore(String gameId, String playerId, double score) {
        String key = DAILY_LEADERBOARD_PREFIX + gameId;
        redisTemplate.opsForZSet().add(key, playerId, score);
    }

    public List<Map<String, Object>> getDailyTopPlayers(String gameId, int limit) {
        String key = DAILY_LEADERBOARD_PREFIX + gameId;
        Set<ZSetOperations.TypedTuple<Object>> topPlayers = 
            redisTemplate.opsForZSet().reverseRangeWithScores(key, 0, (long) limit - 1);
        return convertToList(topPlayers);
    }

    public void updateWeeklyScore(String gameId, String playerId, double score) {
        String key = WEEKLY_LEADERBOARD_PREFIX + gameId;
        redisTemplate.opsForZSet().add(key, playerId, score);
    }

    public List<Map<String, Object>> getWeeklyTopPlayers(String gameId, int limit) {
        String key = WEEKLY_LEADERBOARD_PREFIX + gameId;
        Set<ZSetOperations.TypedTuple<Object>> topPlayers = 
            redisTemplate.opsForZSet().reverseRangeWithScores(key, 0, (long) limit - 1);
        return convertToList(topPlayers);
    }
    
    private List<Map<String, Object>> convertToList(Set<ZSetOperations.TypedTuple<Object>> tuples) {
        if (tuples == null || tuples.isEmpty()) {
            return Collections.emptyList();
        }
        
        List<Map<String, Object>> leaderboard = new ArrayList<>();
        int rank = 1;
        for (ZSetOperations.TypedTuple<Object> tuple : tuples) {
            leaderboard.add(Map.of(
                "rank", rank++,
                "playerId", tuple.getValue(),
                "score", tuple.getScore()
            ));
        }
        
        return leaderboard;
    }
}
