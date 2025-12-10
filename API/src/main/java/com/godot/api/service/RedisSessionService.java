package com.godot.api.service;

import com.godot.api.model.PlayerSession;
import lombok.RequiredArgsConstructor;
import org.springframework.data.redis.core.RedisTemplate;
import org.springframework.stereotype.Service;

import java.time.LocalDateTime;
import java.util.*;
import java.util.concurrent.TimeUnit;

/**
 * service pour gérer les sessions de joueurs en temps réel avec Redis
 */
@Service
@RequiredArgsConstructor
public class RedisSessionService {

    private final RedisTemplate<String, Object> redisTemplate;
    
    private static final String SESSION_PREFIX = "player:session:";
    private static final String ONLINE_PLAYERS_SET = "players:online";
    private static final String ROOM_PREFIX = "room:";
    private static final long SESSION_EXPIRATION = 30; // min

    public void createOrUpdateSession(PlayerSession session) {
        session.setLastActivity(LocalDateTime.now());
        String key = SESSION_PREFIX + session.getPlayerId();
        
        redisTemplate.opsForValue().set(key, session, SESSION_EXPIRATION, TimeUnit.MINUTES);
        
        redisTemplate.opsForSet().add(ONLINE_PLAYERS_SET, session.getPlayerId().toString());
    }

    public PlayerSession getSession(UUID playerId) {
        String key = SESSION_PREFIX + playerId;
        Object session = redisTemplate.opsForValue().get(key);
        return session != null ? (PlayerSession) session : null;
    }

    public void updateActivity(UUID playerId) {
        PlayerSession session = getSession(playerId);
        if (session != null) {
            session.setLastActivity(LocalDateTime.now());
            createOrUpdateSession(session);
        }
    }

    public void updateStatus(UUID playerId, String status) {
        PlayerSession session = getSession(playerId);
        if (session != null) {
            session.setStatus(status);
            createOrUpdateSession(session);
        }
    }

    public void deleteSession(UUID playerId) {
        String key = SESSION_PREFIX + playerId;
        redisTemplate.delete(key);
        redisTemplate.opsForSet().remove(ONLINE_PLAYERS_SET, playerId.toString());
    }

    public Set<String> getOnlinePlayers() {
        Set<Object> players = redisTemplate.opsForSet().members(ONLINE_PLAYERS_SET);
        if (players == null) return new HashSet<>();
        
        Set<String> result = new HashSet<>();
        players.forEach(p -> result.add(p.toString()));
        return result;
    }

    public Long countOnlinePlayers() {
        return redisTemplate.opsForSet().size(ONLINE_PLAYERS_SET);
    }

 
    public void joinRoom(UUID playerId, String roomId) {
        String key = ROOM_PREFIX + roomId;
        redisTemplate.opsForSet().add(key, playerId.toString());
        
        PlayerSession session = getSession(playerId);
        if (session != null) {
            session.setCurrentRoomId(roomId);
            createOrUpdateSession(session);
        }
    }

    public void leaveRoom(UUID playerId, String roomId) {
        String key = ROOM_PREFIX + roomId;
        redisTemplate.opsForSet().remove(key, playerId.toString());
        
        PlayerSession session = getSession(playerId);
        if (session != null) {
            session.setCurrentRoomId(null);
            createOrUpdateSession(session);
        }
    }

    public Set<String> getPlayersInRoom(String roomId) {
        String key = ROOM_PREFIX + roomId;
        Set<Object> players = redisTemplate.opsForSet().members(key);
        if (players == null) return new HashSet<>();
        
        Set<String> result = new HashSet<>();
        players.forEach(p -> result.add(p.toString()));
        return result;
    }


    public Long countPlayersInRoom(String roomId) {
        String key = ROOM_PREFIX + roomId;
        return redisTemplate.opsForSet().size(key);
    }


    public void deleteRoom(String roomId) {
        String key = ROOM_PREFIX + roomId;
        redisTemplate.delete(key);
    }
}
