package com.godot.api.controller;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.data.redis.core.RedisTemplate;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.*;
import java.util.concurrent.TimeUnit;

@RestController
@RequestMapping("/api/sessions")
@CrossOrigin(origins = "*")
public class SessionController {

    private static final String SESSION_PREFIX = "session:";
    private static final String ONLINE_SESSIONS_KEY = "online_sessions";
    private static final String SESSION_ID_KEY = "sessionId";
    private static final String PLAYER_ID_KEY = "playerId";
    private static final String PLAYER_NAME_KEY = "playerName";
    private static final String GAME_ID_KEY = "gameId";
    private static final String PLATFORM_KEY = "platform";
    private static final String CREATED_AT_KEY = "createdAt";
    private static final String STATUS_KEY = "status";
    private static final String LAST_HEARTBEAT_KEY = "lastHeartbeat";
    private static final String SUCCESS_KEY = "success";
    private static final String MESSAGE_KEY = "message";
    private static final String DATA_KEY = "data";
    private static final String ERROR_PREFIX = "Erreur: ";
    private static final String ONLINE_STATUS = "online";
    private static final String SESSION_NOT_FOUND = "Session non trouvée";
    private static final String IS_READY_KEY = "isReady";
    private static final String ROOM_PREFIX = "room:";
    private static final String PLAYERS_SUFFIX = ":players";
    private static final String ROOM_ID_KEY = "roomId";
    private static final String HOST_PLAYER_ID_KEY = "hostPlayerId";
    private static final String HOST_PLAYER_NAME_KEY = "hostPlayerName";
    private static final String ACTIVE_ROOMS_KEY = "active_rooms";
    private static final String ACTIVE_ROOMS_PREFIX = "active_rooms:";
    private static final String CURRENT_ROOM_KEY = "currentRoom";
    private static final String PLAYING_STATUS = "playing";
    private static final String FOOD_SUFFIX = ":food";

    private final RedisTemplate<String, Object> redisTemplate;

    public SessionController(RedisTemplate<String, Object> redisTemplate) {
        this.redisTemplate = redisTemplate;
    }

    /**
     * POST /api/sessions - Créer une nouvelle session
     * Body: {playerId, playerName, gameId, platform}
     * rep: {success: true, message: "...", data: {sessionId: "uuid"}}
     */
    @PostMapping
    public ResponseEntity<Map<String, Object>> createSession(@RequestBody(required = false) Map<String, Object> body) {
        try {
            String sessionId = UUID.randomUUID().toString();

            Map<String, Object> sessionData = new HashMap<>();
            sessionData.put(SESSION_ID_KEY, sessionId);
            sessionData.put(CREATED_AT_KEY, System.currentTimeMillis());
            sessionData.put(STATUS_KEY, ONLINE_STATUS); 
            sessionData.put(LAST_HEARTBEAT_KEY, System.currentTimeMillis());

            if (body != null) {
                if (body.get(PLAYER_ID_KEY) != null) sessionData.put(PLAYER_ID_KEY, body.get(PLAYER_ID_KEY).toString());
                if (body.get(PLAYER_NAME_KEY) != null) sessionData.put(PLAYER_NAME_KEY, body.get(PLAYER_NAME_KEY).toString());
                if (body.get(GAME_ID_KEY) != null) sessionData.put(GAME_ID_KEY, body.get(GAME_ID_KEY).toString());
                if (body.get(PLATFORM_KEY) != null) sessionData.put(PLATFORM_KEY, body.get(PLATFORM_KEY).toString());
            }

            String key = SESSION_PREFIX + sessionId;
            redisTemplate.opsForHash().putAll(key, sessionData);
            redisTemplate.expire(key, 10, TimeUnit.MINUTES);

            redisTemplate.opsForSet().add(ONLINE_SESSIONS_KEY, sessionId);

            return ResponseEntity.ok(Map.of(
                    SUCCESS_KEY, true,
                    MESSAGE_KEY, "Session créée avec succès",
                    DATA_KEY, Map.of(SESSION_ID_KEY, sessionId)
            ));
        } catch (Exception e) {
            return ResponseEntity.status(500).body(Map.of(
                    SUCCESS_KEY, false,
                    MESSAGE_KEY, "Erreur lors de la création de session: " + e.getMessage()
            ));
        }
    }

    /**
     * PUT /api/sessions/{playerId}/heartbeat
     * Header: X-Session-UUID
     * rep: {success: true, message: "..."}
     */
    @PutMapping("/{playerId}/heartbeat")
    public ResponseEntity<Map<String, Object>> heartbeat(
            @PathVariable String playerId,
            @RequestHeader(value = "X-Session-UUID", required = false) String sessionUuid
    ) {
        try {
            if (sessionUuid == null || sessionUuid.isEmpty()) {
                return ResponseEntity.badRequest().body(Map.of(
                        SUCCESS_KEY, false,
                        MESSAGE_KEY, "Session UUID manquant dans le header X-Session-UUID"
                ));
            }

            String key = SESSION_PREFIX + sessionUuid;
            if (!Boolean.TRUE.equals(redisTemplate.hasKey(key))) {
                return ResponseEntity.status(404).body(Map.of(
                        SUCCESS_KEY, false,
                        MESSAGE_KEY, SESSION_NOT_FOUND
                ));
            }
            redisTemplate.opsForHash().put(key, LAST_HEARTBEAT_KEY, System.currentTimeMillis());
            redisTemplate.opsForHash().put(key, PLAYER_ID_KEY, playerId);
            redisTemplate.expire(key, 10, TimeUnit.MINUTES);

            return ResponseEntity.ok(Map.of(
                    SUCCESS_KEY, true,
                    MESSAGE_KEY, "Heartbeat enregistré"
            ));
        } catch (Exception e) {
            return ResponseEntity.status(500).body(Map.of(
                    SUCCESS_KEY, false,
                    MESSAGE_KEY, "Erreur heartbeat: " + e.getMessage()
            ));
        }
    }

    @PutMapping("/{playerId}/status")
    public ResponseEntity<Map<String, Object>> updateStatus(
            @PathVariable String playerId,
            @RequestParam String status,
            @RequestHeader(value = "X-Session-UUID", required = false) String sessionUuid
    ) {
        try {
            if (sessionUuid == null || sessionUuid.isEmpty()) {
                return ResponseEntity.badRequest().body(Map.of(
                        SUCCESS_KEY, false,
                        MESSAGE_KEY, "Session UUID manquant"
                ));
            }

            String key = SESSION_PREFIX + sessionUuid;

            if (!Boolean.TRUE.equals(redisTemplate.hasKey(key))) {
                return ResponseEntity.status(404).body(Map.of(
                        SUCCESS_KEY, false,
                        MESSAGE_KEY, SESSION_NOT_FOUND
                ));
            }

            redisTemplate.opsForHash().put(key, STATUS_KEY, status);
            redisTemplate.opsForHash().put(key, PLAYER_ID_KEY, playerId);
            redisTemplate.opsForHash().put(key, "updatedAt", System.currentTimeMillis());

            return ResponseEntity.ok(Map.of(
                    SUCCESS_KEY, true,
                    MESSAGE_KEY, "Statut mis à jour: " + status
            ));
        } catch (Exception e) {
            return ResponseEntity.status(500).body(Map.of(
                    SUCCESS_KEY, false,
                    MESSAGE_KEY, ERROR_PREFIX + e.getMessage()
            ));
        }
    }

    @PutMapping("/{sessionId}/ready")
    public ResponseEntity<Map<String, Object>> setReady(
            @PathVariable String sessionId,
            @RequestParam(defaultValue = "true") Boolean isReady
    ) {
        try {
            String key = SESSION_PREFIX + sessionId;

            if (!Boolean.TRUE.equals(redisTemplate.hasKey(key))) {
                return ResponseEntity.status(404).body(Map.of(
                        SUCCESS_KEY, false,
                        MESSAGE_KEY, SESSION_NOT_FOUND
                ));
            }

            redisTemplate.opsForHash().put(key, IS_READY_KEY, isReady);
            redisTemplate.opsForHash().put(key, "readyAt", System.currentTimeMillis());

            return ResponseEntity.ok(Map.of(
                    SUCCESS_KEY, Boolean.TRUE,
                    MESSAGE_KEY, isReady ? "Joueur prêt" : "Joueur pas prêt",
                    IS_READY_KEY, isReady
            ));
        } catch (Exception e) {
            return ResponseEntity.status(500).body(Map.of(
                    SUCCESS_KEY, Boolean.FALSE,
                    MESSAGE_KEY, ERROR_PREFIX + e.getMessage()
            ));
        }
    }

    @PostMapping("/{sessionId}/room/{roomId}/join")
    public ResponseEntity<Map<String, Object>> joinRoom(
            @PathVariable String sessionId,
            @PathVariable String roomId
    ) {
        try {
            String sessionKey = SESSION_PREFIX + sessionId;
            Boolean exists = redisTemplate.hasKey(sessionKey);

            if (exists == null || !exists) {
                return ResponseEntity.badRequest().body(Map.of(
                        SUCCESS_KEY, false,
                        MESSAGE_KEY, "Session non trouvée: " + sessionId
                ));
            }

            Object playerIdObj = redisTemplate.opsForHash().get(sessionKey, PLAYER_ID_KEY);
            Object playerNameObj = redisTemplate.opsForHash().get(sessionKey, PLAYER_NAME_KEY);
            Object gameIdObj = redisTemplate.opsForHash().get(sessionKey, GAME_ID_KEY);
            String playerId = playerIdObj != null ? playerIdObj.toString() : sessionId;
            String playerName = playerNameObj != null ? playerNameObj.toString() : "Unknown";
            String gameId = gameIdObj != null ? gameIdObj.toString() : "unknown";
            String roomKey = ROOM_PREFIX + roomId + PLAYERS_SUFFIX;
            redisTemplate.opsForSet().add(roomKey, playerId);
            String roomInfoKey = ROOM_PREFIX + roomId + ":info";
            Map<String, Object> roomInfo = new HashMap<>();
            roomInfo.put(ROOM_ID_KEY, roomId);
            roomInfo.put(GAME_ID_KEY, gameId);
            roomInfo.put(CREATED_AT_KEY, System.currentTimeMillis());
            roomInfo.put(HOST_PLAYER_ID_KEY, playerId);
            roomInfo.put(HOST_PLAYER_NAME_KEY, playerName);
            redisTemplate.opsForHash().putAll(roomInfoKey, roomInfo);
            redisTemplate.expire(roomInfoKey, 30, TimeUnit.MINUTES);
            redisTemplate.opsForSet().add(ACTIVE_ROOMS_KEY, roomId);
            redisTemplate.opsForSet().add(ACTIVE_ROOMS_PREFIX + gameId, roomId);
            redisTemplate.opsForHash().put(sessionKey, CURRENT_ROOM_KEY, roomId);
            redisTemplate.opsForHash().put(sessionKey, STATUS_KEY, PLAYING_STATUS);

            return ResponseEntity.ok(Map.of(
                    SUCCESS_KEY, true,
                    MESSAGE_KEY, "Room " + roomId + " rejointe",
                    ROOM_ID_KEY, roomId,
                    PLAYER_ID_KEY, playerId
            ));
        } catch (Exception e) {
            return ResponseEntity.status(500).body(Map.of(
                    SUCCESS_KEY, false,
                    MESSAGE_KEY, ERROR_PREFIX + e.getMessage()
            ));
        }
    }

    /**
     * POST /api/sessions/{playerId}/room/{roomId}/leave
     * rep: {success: true, message: "..."}
     */
    @PostMapping("/{playerId}/room/{roomId}/leave")
    public ResponseEntity<Map<String, Object>> leaveRoom(
            @PathVariable String playerId,
            @PathVariable String roomId
    ) {
        try {
            String roomKey = ROOM_PREFIX + roomId + PLAYERS_SUFFIX;
            redisTemplate.opsForSet().remove(roomKey, playerId);

            return ResponseEntity.ok(Map.of(
                    SUCCESS_KEY, true,
                    MESSAGE_KEY, "Room quittée"
            ));
        } catch (Exception e) {
            return ResponseEntity.status(500).body(Map.of(
                    SUCCESS_KEY, false,
                    MESSAGE_KEY, ERROR_PREFIX + e.getMessage()
            ));
        }
    }

    /**
     * GET /api/sessions/rooms
     * liste toutes les rooms actives
     * rep : {success: true, data: [{roomId, gameId, playerCount, hostPlayerName}, ...]}
     */
    @GetMapping("/rooms")
    public ResponseEntity<Map<String, Object>> listRooms(@RequestParam(required = false) String gameId) {
        try {
            Set<Object> roomIds = getRoomIds(gameId);
            List<Map<String, Object>> rooms = buildRoomsList(roomIds, gameId);

            return ResponseEntity.ok(Map.of(
                    SUCCESS_KEY, true,
                    MESSAGE_KEY, "Liste des rooms",
                    DATA_KEY, rooms
            ));
        } catch (Exception e) {
            return ResponseEntity.status(500).body(Map.of(
                    SUCCESS_KEY, false,
                    MESSAGE_KEY, ERROR_PREFIX + e.getMessage()
            ));
        }
    }

    private Set<Object> getRoomIds(String gameId) {
        if (gameId != null && !gameId.isEmpty()) {
            return redisTemplate.opsForSet().members(ACTIVE_ROOMS_PREFIX + gameId);
        }
        return redisTemplate.opsForSet().members(ACTIVE_ROOMS_KEY);
    }

    private List<Map<String, Object>> buildRoomsList(Set<Object> roomIds, String gameId) {
        List<Map<String, Object>> rooms = new ArrayList<>();
        if (roomIds != null) {
            for (Object roomIdObj : roomIds) {
                String roomId = roomIdObj.toString();
                addRoomToList(roomId, gameId, rooms);
            }
        }
        return rooms;
    }

    private void addRoomToList(String roomId, String gameId, List<Map<String, Object>> rooms) {
        String roomInfoKey = ROOM_PREFIX + roomId + ":info";
        String roomPlayersKey = ROOM_PREFIX + roomId + PLAYERS_SUFFIX;

        if (Boolean.TRUE.equals(redisTemplate.hasKey(roomInfoKey))) {
            Map<Object, Object> roomInfo = redisTemplate.opsForHash().entries(roomInfoKey);
            Long playerCount = redisTemplate.opsForSet().size(roomPlayersKey);

            Map<String, Object> room = new HashMap<>();
            room.put(ROOM_ID_KEY, roomId);
            room.put(GAME_ID_KEY, roomInfo.get(GAME_ID_KEY));
            room.put(HOST_PLAYER_NAME_KEY, roomInfo.get(HOST_PLAYER_NAME_KEY));
            room.put(HOST_PLAYER_ID_KEY, roomInfo.get(HOST_PLAYER_ID_KEY));
            room.put("playerCount", playerCount != null ? playerCount : 0);
            room.put(CREATED_AT_KEY, roomInfo.get(CREATED_AT_KEY));
            rooms.add(room);
        } else {
            cleanupInactiveRoom(roomId, gameId);
        }
    }

    private void cleanupInactiveRoom(String roomId, String gameId) {
        redisTemplate.opsForSet().remove(ACTIVE_ROOMS_KEY, roomId);
        if (gameId != null) {
            redisTemplate.opsForSet().remove(ACTIVE_ROOMS_PREFIX + gameId, roomId);
        }
    }

    /**
     * GET /api/sessions/room/{roomId}/players
     rep: {success: true, data: [{playerId, playerName, isReady, sessionId}, ...]}
     */
    @GetMapping("/room/{roomId}/players")
    public ResponseEntity<Map<String, Object>> getRoomPlayers(@PathVariable String roomId) {
        try {
            List<Map<String, Object>> players = buildPlayersList(roomId);

            return ResponseEntity.ok(Map.of(
                    SUCCESS_KEY, true,
                    MESSAGE_KEY, "Joueurs de la room " + roomId,
                    DATA_KEY, players,
                    "count", players.size()
            ));
        } catch (Exception e) {
            return ResponseEntity.status(500).body(Map.of(
                    SUCCESS_KEY, false,
                    MESSAGE_KEY, ERROR_PREFIX + e.getMessage()
            ));
        }
    }

    private List<Map<String, Object>> buildPlayersList(String roomId) {
        List<Map<String, Object>> players = new ArrayList<>();
        Set<String> sessionKeys = redisTemplate.keys(SESSION_PREFIX + "*");

        if (sessionKeys != null) {
            for (String sessionKey : sessionKeys) {
                addPlayerIfInRoom(sessionKey, roomId, players);
            }
        }
        return players;
    }

    private void addPlayerIfInRoom(String sessionKey, String roomId, List<Map<String, Object>> players) {
        Map<Object, Object> session = redisTemplate.opsForHash().entries(sessionKey);
        Object currentRoom = session.get(CURRENT_ROOM_KEY);

        if (currentRoom != null && roomId.equals(currentRoom.toString())) {
            Map<String, Object> playerInfo = new HashMap<>();
            playerInfo.put(PLAYER_ID_KEY, session.get(PLAYER_ID_KEY));
            playerInfo.put(PLAYER_NAME_KEY, session.get(PLAYER_NAME_KEY) != null ? session.get(PLAYER_NAME_KEY) : "Joueur");
            playerInfo.put(SESSION_ID_KEY, session.get(SESSION_ID_KEY));
            playerInfo.put(IS_READY_KEY, Boolean.TRUE.equals(session.get(IS_READY_KEY)));
            playerInfo.put(STATUS_KEY, session.get(STATUS_KEY));
            players.add(playerInfo);
        }
    }

    @GetMapping("/room/{roomId}/count")
    public ResponseEntity<Map<String, Object>> getRoomPlayerCount(@PathVariable String roomId) {
        try {
            String roomKey = ROOM_PREFIX + roomId + PLAYERS_SUFFIX;
            Long count = redisTemplate.opsForSet().size(roomKey);

            return ResponseEntity.ok(Map.of(
                    SUCCESS_KEY, true,
                    MESSAGE_KEY, "Nombre de joueurs",
                    DATA_KEY, count != null ? count : 0
            ));
        } catch (Exception e) {
            return ResponseEntity.status(500).body(Map.of(
                    SUCCESS_KEY, false,
                    MESSAGE_KEY, ERROR_PREFIX + e.getMessage()
            ));
        }
    }

    @GetMapping("/online")
    public ResponseEntity<Map<String, Object>> getOnlinePlayers(
            @RequestParam(required = false) String gameId,
            @RequestParam(required = false) String roomId
    ) {
        try {
            Set<String> keys = redisTemplate.keys("session:*");
            List<Map<String, Object>> onlineSessions = new ArrayList<>();

            if (keys != null) {
                for (String key : keys) {
                    Map<Object, Object> session = redisTemplate.opsForHash().entries(key);

                    // Filtrer seulement les sessions ONLINE_STATUS ou PLAYING_STATUS
                    String status = (String) session.get(STATUS_KEY);
                    if (ONLINE_STATUS.equals(status) || PLAYING_STATUS.equals(status)) {
                        // Filtrer par gameId si fourni
                        if (gameId != null && !gameId.isEmpty()) {
                            Object sessionGameId = session.get(GAME_ID_KEY);
                            if (sessionGameId == null || !gameId.equals(sessionGameId.toString())) {
                                continue;
                            }
                        }
                        
                        // Filtrer par roomId si fourni
                        if (roomId != null && !roomId.isEmpty()) {
                            Object sessionRoomId = session.get(CURRENT_ROOM_KEY);
                            if (sessionRoomId == null || !roomId.equals(sessionRoomId.toString())) {
                                continue;
                            }
                        }
                        
                        Map<String, Object> sessionInfo = new HashMap<>();
                        sessionInfo.put(SESSION_ID_KEY, session.get(SESSION_ID_KEY));
                        sessionInfo.put(PLAYER_ID_KEY, session.get(PLAYER_ID_KEY));
                        sessionInfo.put(PLAYER_NAME_KEY, session.get(PLAYER_NAME_KEY));
                        sessionInfo.put(GAME_ID_KEY, session.get(GAME_ID_KEY));
                        sessionInfo.put(STATUS_KEY, status);
                        sessionInfo.put(CURRENT_ROOM_KEY, session.get(CURRENT_ROOM_KEY));
                        onlineSessions.add(sessionInfo);
                    }
                }
            }

            return ResponseEntity.ok(Map.of(
                    SUCCESS_KEY, true,
                    MESSAGE_KEY, "Sessions en ligne",
                    DATA_KEY, onlineSessions
            ));
        } catch (Exception e) {
            return ResponseEntity.status(500).body(Map.of(
                    SUCCESS_KEY, false,
                    MESSAGE_KEY, ERROR_PREFIX + e.getMessage()
            ));
        }
    }

    /**
     * GET /api/sessions/online/count
     * rep: {success: true, data: 5}
     */
    @GetMapping("/online/count")
    public ResponseEntity<Map<String, Object>> getOnlineCount(
            @RequestParam(required = false) String gameId
    ) {
        try {
            Set<String> keys = redisTemplate.keys("session:*");
            int count = 0;

            if (keys != null) {
                for (String key : keys) {
                    Map<Object, Object> session = redisTemplate.opsForHash().entries(key);
                    String status = (String) session.get(STATUS_KEY);
                    if (ONLINE_STATUS.equals(status) || PLAYING_STATUS.equals(status)) {
                        // Filtrer par gameId si fourni
                        if (gameId != null && !gameId.isEmpty()) {
                            Object sessionGameId = session.get(GAME_ID_KEY);
                            if (sessionGameId == null || !gameId.equals(sessionGameId.toString())) {
                                continue;
                            }
                        }
                        count++;
                    }
                }
            }

            return ResponseEntity.ok(Map.of(
                    SUCCESS_KEY, true,
                    MESSAGE_KEY, "Nombre de joueurs en ligne",
                    DATA_KEY, count
            ));
        } catch (Exception e) {
            return ResponseEntity.status(500).body(Map.of(
                    SUCCESS_KEY, false,
                    MESSAGE_KEY, ERROR_PREFIX + e.getMessage()
            ));
        }
    }

    /**
     * DELETE /api/sessions/{playerId}
     * Header: X-Session-UUID
     * rep: {success: true, message: "..."}
     */
    @DeleteMapping("/{playerId}")
    public ResponseEntity<Map<String, Object>> deleteSession(
            @PathVariable String playerId,
            @RequestHeader(value = "X-Session-UUID", required = false) String sessionUuid
    ) {
        try {
            if (sessionUuid != null && !sessionUuid.isEmpty()) {
                String key = SESSION_PREFIX + sessionUuid;
                String currentRoom = (String) redisTemplate.opsForHash().get(key, CURRENT_ROOM_KEY);
                if (currentRoom != null) {
                    redisTemplate.opsForSet().remove(ROOM_PREFIX + currentRoom + PLAYERS_SUFFIX, playerId);
                }
                redisTemplate.delete(key);

                return ResponseEntity.ok(Map.of(
                        SUCCESS_KEY, true,
                        MESSAGE_KEY, "Session supprimée"
                ));
            }

            return ResponseEntity.status(HttpStatus.BAD_REQUEST).body(Map.of(
                    SUCCESS_KEY, false,
                    MESSAGE_KEY, "Session UUID manquant"
            ));
        } catch (Exception e) {
            return ResponseEntity.status(500).body(Map.of(
                    SUCCESS_KEY, false,
                    MESSAGE_KEY, ERROR_PREFIX + e.getMessage()
            ));
        }
    }

    /**
     * DELETE /api/sessions/room/{roomId}
     * rep: {success: true, message: "..."}
     */
    @DeleteMapping("/room/{roomId}")
    public ResponseEntity<Map<String, Object>> deleteRoom(@PathVariable String roomId) {
        try {
            String roomKey = ROOM_PREFIX + roomId + PLAYERS_SUFFIX;
            redisTemplate.delete(roomKey);

            return ResponseEntity.ok(Map.of(
                    SUCCESS_KEY, true,
                    MESSAGE_KEY, "Room supprimée"
            ));
        } catch (Exception e) {
            return ResponseEntity.status(500).body(Map.of(
                    SUCCESS_KEY, false,
                    MESSAGE_KEY, ERROR_PREFIX + e.getMessage()
            ));
        }
    }

    /**
     * PUT /api/sessions/room/{roomId}/gamestate
     * màj l'état du jeu (position serpent, pomme, score)
     * Body: {playerId, playerName, snake: [[x,y], ...], direction: [x,y], score, food: [x,y]}
     */
    @PutMapping("/room/{roomId}/gamestate")
    public ResponseEntity<Map<String, Object>> updateGameState(
            @PathVariable String roomId,
            @RequestBody Map<String, Object> body
    ) {
        try {
            String playerId = body.get(PLAYER_ID_KEY) != null ? body.get(PLAYER_ID_KEY).toString() : "";
            String gameStateKey = ROOM_PREFIX + roomId + ":gamestate:" + playerId;
            Map<String, Object> gameState = new HashMap<>();
            gameState.put(PLAYER_ID_KEY, playerId);
            gameState.put(PLAYER_NAME_KEY, body.get(PLAYER_NAME_KEY));
            gameState.put("snake", body.get("snake"));
            gameState.put("direction", body.get("direction"));
            gameState.put("score", body.get("score"));
            gameState.put("updatedAt", System.currentTimeMillis());

            if (body.get("food") != null) {
                String foodKey = ROOM_PREFIX + roomId + FOOD_SUFFIX;
                redisTemplate.opsForValue().set(foodKey, body.get("food").toString());
                redisTemplate.expire(foodKey, 5, TimeUnit.MINUTES);
            }

            redisTemplate.opsForValue().set(gameStateKey, gameState);
            redisTemplate.expire(gameStateKey, 30, TimeUnit.SECONDS);

            return ResponseEntity.ok(Map.of(
                    SUCCESS_KEY, true,
                    MESSAGE_KEY, "État du jeu mis à jour"
            ));
        } catch (Exception e) {
            return ResponseEntity.status(500).body(Map.of(
                    SUCCESS_KEY, false,
                    MESSAGE_KEY, ERROR_PREFIX + e.getMessage()
            ));
        }
    }

    /**
     * GET /api/sessions/room/{roomId}/gamestate
     * Récupère l'état de tous les joueurs dans la room
     * rep: {success: true, data: {players: [...], food: [x,y]}}
     */
    @GetMapping("/room/{roomId}/gamestate")
    public ResponseEntity<Map<String, Object>> getGameState(@PathVariable String roomId) {
        try {
            List<Object> players = new ArrayList<>();
            Set<String> keys = redisTemplate.keys(ROOM_PREFIX + roomId + ":gamestate:*");
            if (keys != null) {
                for (String key : keys) {
                    Object state = redisTemplate.opsForValue().get(key);
                    if (state != null) {
                        players.add(state);
                    }
                }
            }

            String foodKey = ROOM_PREFIX + roomId + FOOD_SUFFIX;
            Object food = redisTemplate.opsForValue().get(foodKey);

            Map<String, Object> result = new HashMap<>();
            result.put("players", players);
            result.put("food", food);

            return ResponseEntity.ok(Map.of(
                    SUCCESS_KEY, true,
                    MESSAGE_KEY, "État du jeu",
                    DATA_KEY, result
            ));
        } catch (Exception e) {
            return ResponseEntity.status(500).body(Map.of(
                    SUCCESS_KEY, false,
                    MESSAGE_KEY, ERROR_PREFIX + e.getMessage()
            ));
        }
    }

    /**
     * PUT /api/sessions/room/{roomId}/food
     * Met à jour la position de la pomme (host seulement)
     */
    @PutMapping("/room/{roomId}/food")
    public ResponseEntity<Map<String, Object>> updateFood(
            @PathVariable String roomId,
            @RequestBody Map<String, Object> body
    ) {
        try {
            String foodKey = ROOM_PREFIX + roomId + FOOD_SUFFIX;

            @SuppressWarnings("unchecked")
            List<Number> foodPos = (List<Number>) body.get("food");
            if (foodPos != null && foodPos.size() == 2) {
                String foodStr = foodPos.get(0).intValue() + "," + foodPos.get(1).intValue();
                redisTemplate.opsForValue().set(foodKey, foodStr);
                redisTemplate.expire(foodKey, 5, TimeUnit.MINUTES);
            }

            return ResponseEntity.ok(Map.of(
                    SUCCESS_KEY, true,
                    MESSAGE_KEY, "Position pomme mise à jour"
            ));
        } catch (Exception e) {
            return ResponseEntity.status(500).body(Map.of(
                    SUCCESS_KEY, false,
                    MESSAGE_KEY, ERROR_PREFIX + e.getMessage()
            ));
        }
    }
}