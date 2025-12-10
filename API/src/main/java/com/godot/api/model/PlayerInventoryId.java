package com.godot.api.model;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.io.Serializable;

/**
 * Classe de clé composite pour PlayerInventory
 */
@Data
@NoArgsConstructor
@AllArgsConstructor
public class PlayerInventoryId implements Serializable {
    private String playerId;
    private Integer itemId;
}
