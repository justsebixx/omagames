package com.godot.api.config;

import com.fasterxml.jackson.databind.ObjectMapper;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.data.redis.core.RedisTemplate;
import org.springframework.stereotype.Component;
import org.springframework.web.socket.CloseStatus;
import org.springframework.web.socket.TextMessage;
import org.springframework.web.socket.WebSocketSession;
import org.springframework.web.socket.handler.TextWebSocketHandler;

import java.io.IOException;
import java.util.*;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.TimeUnit;

/**
 * Handler WebSocket raw pour Godot
 */
@Component
public class RawWebSocketHandler extends TextWebSocketHandler {

    private static final Logger logger = LoggerFactory.getLogger(RawWebSocketHandler.class);
    
    @Value("${websocket.path.room:/room/}")
    private String roomPath;
    
    @Value("${websocket.path.game:/game/}")
    private String gamePath;
    
    private static final String PLAYER_NAME_KEY = "playerName";
    private static final String PLAYER_ID_KEY = "playerId";
    private static final String SESSION_ID_KEY = "sessionId";
    private static final String IS_READY_KEY = "isReady";
    private static final String TIMESTAMP_KEY = "timestamp";

    private final ObjectMapper objectMapper = new ObjectMapper();
    private final Map<String, Set<WebSocketSession>> roomSessions = new ConcurrentHashMap<>();
    private final Map<String, Map<String, Object>> sessionInfos = new ConcurrentHashMap<>();
    private final RedisTemplate<String, Object> redisTemplate;

    public RawWebSocketHandler(RedisTemplate<String, Object> redisTemplate) {
        this.redisTemplate = redisTemplate;
    }

    @Override
    public void afterConnectionEstablished(WebSocketSession session) {
        logger.info("Nouvelle connexion: {}", session.getId());
    }

    @Override
    protected void handleTextMessage(WebSocketSession session, TextMessage message) throws Exception {
        try {
            Map<String, Object> data = objectMapper.readValue(message.getPayload(), Map.class);
            String destination = (String) data.get("destination");
            Map<String, Object> payload = (Map<String, Object>) data.get("payload");
            
            if (destination == null || payload == null) {
                sendError(session, "Format invalide: destination et payload requis");
                return;
            }

            logger.debug("Message reçu: {}", destination);
            routeMessage(session, destination, payload);

        } catch (IOException e) {
            logger.error("Erreur de traitement du message: {}", e.getMessage());
            if (session.isOpen()) {
                sendError(session, "Erreur: " + e.getMessage());
            }
        }
    }

    private void routeMessage(WebSocketSession session, String destination, Map<String, Object> payload) {
        try {
            if (destination.contains("/ping")) {
                // Répondre au ping pour maintenir la connexion active
                if (session.isOpen()) {
                    Map<String, Object> pong = new HashMap<>();
                    pong.put("type", "pong");
                    pong.put("timestamp", System.currentTimeMillis());
                    session.sendMessage(new TextMessage(objectMapper.writeValueAsString(pong)));
                }
                return;
            }
            
            if (destination.contains(roomPath)) {
                routeRoomMessage(session, destination, payload);
            } else if (destination.contains(gamePath)) {
                routeGameMessage(destination, payload);
            } else {
                sendError(session, "Destination inconnue: " + destination);
            }
        } catch (Exception e) {
            logger.error("Erreur lors du routage du message: {}", e.getMessage(), e);
            try {
                if (session.isOpen()) {
                    sendError(session, "Erreur serveur: " + e.getMessage());
                }
            } catch (IOException ex) {
                logger.error("Impossible d'envoyer l'erreur au client: {}", ex.getMessage());
            }
        }
    }

    private void routeRoomMessage(WebSocketSession session, String destination, Map<String, Object> payload) throws IOException {
        if (destination.contains("/join")) {
            handleJoinRoom(session, destination, payload);
        } else if (destination.contains("/leave")) {
            handleLeaveRoom(session, destination, payload);
        } else if (destination.contains("/ready")) {
            handleReady(destination, payload);
        }
    }

    private void routeGameMessage(String destination, Map<String, Object> payload){
        if (destination.contains("/move")) {
            handleMove(destination, payload);
        } else if (destination.contains("/state")) {
            handleGameState(destination, payload);
        } else if (destination.contains("/end")) {
            handleGameEnd(destination, payload);
        }
    }

    @Override
    public void afterConnectionClosed(WebSocketSession session, CloseStatus status) {
        logger.info("Déconnexion: {}", session.getId());
        
        Map<String, Object> info = sessionInfos.remove(session.getId());
        if (info != null) {
            String roomId = (String) info.get("roomId");
            String playerName = (String) info.get(PLAYER_NAME_KEY);
            String playerId = (String) info.get(PLAYER_ID_KEY);
            
            if (roomId != null) {
                Set<WebSocketSession> sessions = roomSessions.get(roomId);
                if (sessions != null) {
                    sessions.remove(session);
                }

                Map<String, Object> leaveMsg = new HashMap<>();
                leaveMsg.put("type", "player_left");
                leaveMsg.put(PLAYER_ID_KEY, playerId);
                leaveMsg.put(PLAYER_NAME_KEY, playerName);
                broadcastToRoom(roomId, leaveMsg);
            }
        }
    }

    private String extractRoomId(String destination) {
        String[] parts = destination.split("/");
        for (int i = 0; i < parts.length - 1; i++) {
            if ("room".equals(parts[i]) || "game".equals(parts[i])) {
                return parts[i + 1];
            }
        }
        return null;
    }

    private void handleJoinRoom(WebSocketSession session, String destination, Map<String, Object> payload) throws IOException {
        String roomId = extractRoomId(destination);
        String sessionId = (String) payload.get(SESSION_ID_KEY);
        String playerId = (String) payload.get(PLAYER_ID_KEY);
        String playerName = (String) payload.get(PLAYER_NAME_KEY);

        if (roomId == null) {
            sendError(session, "roomId manquant dans la destination");
            return;
        }

        Map<String, Object> info = new HashMap<>();
        info.put("roomId", roomId);
        info.put(SESSION_ID_KEY, sessionId);
        info.put(PLAYER_ID_KEY, playerId);
        info.put(PLAYER_NAME_KEY, playerName);
        sessionInfos.put(session.getId(), info);

        roomSessions.computeIfAbsent(roomId, k -> ConcurrentHashMap.newKeySet()).add(session);

        if (sessionId != null) {
            String sessionKey = "session:" + sessionId;
            redisTemplate.opsForHash().put(sessionKey, "currentRoom", roomId);
            redisTemplate.opsForHash().put(sessionKey, "status", "in_room");
            redisTemplate.expire(sessionKey, 30, TimeUnit.MINUTES);
        }

        logger.info("{} a rejoint la room {}", playerName, roomId);
        Map<String, Object> joinMsg = new HashMap<>();
        joinMsg.put("type", "player_joined");
        joinMsg.put(PLAYER_ID_KEY, playerId);
        joinMsg.put(PLAYER_NAME_KEY, playerName);
        joinMsg.put("players", getPlayersInRoom(roomId));
        broadcastToRoom(roomId, joinMsg);
    }

    private void handleLeaveRoom(WebSocketSession session, String destination, Map<String, Object> payload) throws IOException {
        String roomId = extractRoomId(destination);
        String playerId = (String) payload.get(PLAYER_ID_KEY);
        String playerName = (String) payload.get(PLAYER_NAME_KEY);

        if (roomId != null) {
            Set<WebSocketSession> sessions = roomSessions.get(roomId);
            if (sessions != null) {
                sessions.remove(session);
            }
            sessionInfos.remove(session.getId());

            Map<String, Object> leaveMsg = new HashMap<>();
            leaveMsg.put("type", "player_left");
            leaveMsg.put(PLAYER_ID_KEY, playerId);
            leaveMsg.put(PLAYER_NAME_KEY, playerName);
            broadcastToRoom(roomId, leaveMsg);
        }
    }

    private void handleReady(String destination, Map<String, Object> payload) throws IOException {
        String roomId = extractRoomId(destination);
        String sessionId = (String) payload.get(SESSION_ID_KEY);
        String playerName = (String) payload.get(PLAYER_NAME_KEY);
        Boolean isReady = (Boolean) payload.getOrDefault(IS_READY_KEY, true);

        if (sessionId != null) {
            String sessionKey = "session:" + sessionId;
            redisTemplate.opsForHash().put(sessionKey, IS_READY_KEY, isReady);
        }

        Map<String, Object> readyMsg = new HashMap<>();
        readyMsg.put("type", "player_ready");
        readyMsg.put(PLAYER_NAME_KEY, playerName);
        readyMsg.put(IS_READY_KEY, isReady);
        broadcastToRoom(roomId, readyMsg);
    }

    private void handleMove(String destination, Map<String, Object> payload) {
        String roomId = extractRoomId(destination);
        
        payload.put("type", "player_move");
        payload.put(TIMESTAMP_KEY, System.currentTimeMillis());
        
        broadcastToRoom(roomId, payload);
    }

    private void handleGameState(String destination, Map<String, Object> payload) {
        String roomId = extractRoomId(destination);
        
        payload.put("type", "game_state");
        payload.put(TIMESTAMP_KEY, System.currentTimeMillis());
        
        broadcastToRoom(roomId, payload);
    }

    private void handleGameEnd(String destination, Map<String, Object> payload) {
        String roomId = extractRoomId(destination);
        
        payload.put("type", "game_end");
        payload.put(TIMESTAMP_KEY, System.currentTimeMillis());
        
        broadcastToRoom(roomId, payload);
    }

    private List<Map<String, Object>> getPlayersInRoom(String roomId) {
        List<Map<String, Object>> players = new ArrayList<>();
        Set<WebSocketSession> sessions = roomSessions.get(roomId);
        
        if (sessions != null) {
            for (WebSocketSession s : sessions) {
                Map<String, Object> info = sessionInfos.get(s.getId());
                if (info != null) {
                    Map<String, Object> player = new HashMap<>();
                    player.put(PLAYER_ID_KEY, info.get(PLAYER_ID_KEY));
                    player.put(PLAYER_NAME_KEY, info.get(PLAYER_NAME_KEY));
                    players.add(player);
                }
            }
        }
        return players;
    }

    private void broadcastToRoom(String roomId, Map<String, Object> message) {
        Set<WebSocketSession> sessions = roomSessions.get(roomId);
        if (sessions == null) return;

        String jsonMessage;
        try {
            jsonMessage = objectMapper.writeValueAsString(message);
        } catch (Exception e) {
            logger.error("Erreur JSON: {}", e.getMessage());
            return;
        }

        // Créer une copie pour éviter ConcurrentModificationException
        List<WebSocketSession> sessionsList = new ArrayList<>(sessions);
        
        for (WebSocketSession s : sessionsList) {
            if (s.isOpen()) {
                try {
                    synchronized (s) {
                        s.sendMessage(new TextMessage(jsonMessage));
                    }
                } catch (IOException e) {
                    logger.error("Erreur envoi au client {}: {}", s.getId(), e.getMessage());
                    // Retirer la session problématique
                    sessions.remove(s);
                    try {
                        s.close();
                    } catch (IOException ex) {
                        logger.error("Erreur fermeture session: {}", ex.getMessage());
                    }
                }
            } else {
                // Nettoyer les sessions fermées
                sessions.remove(s);
            }
        }
    }

    private void sendError(WebSocketSession session, String message) throws IOException {
        Map<String, Object> error = new HashMap<>();
        error.put("type", "error");
        error.put("message", message);
        session.sendMessage(new TextMessage(objectMapper.writeValueAsString(error)));
    }
}
