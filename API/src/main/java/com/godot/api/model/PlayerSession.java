package com.godot.api.model;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.io.Serializable;
import java.time.LocalDateTime;
import java.util.UUID;

/**
 * Session de joueur en ligne (stockée dans Redis)
 */
@Data
@NoArgsConstructor
@AllArgsConstructor
public class PlayerSession implements Serializable {
    
    private UUID playerId;
    private String username;
    private String gameId;
    private String status; // en ligne ou hors ligne, afk etc.
    private LocalDateTime lastActivity;
    private String ipAddress;
    private String currentRoomId;
    private Integer score;
    private String gameMode;
}
