package com.godot.api.model;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.io.Serializable;
import java.util.UUID;

/**
 * Classe de clé pour PlayerGameStats
 */
@Data
@NoArgsConstructor
@AllArgsConstructor
public class PlayerGameStatsId implements Serializable {
    private UUID playerId;
    private String gameId;
}
