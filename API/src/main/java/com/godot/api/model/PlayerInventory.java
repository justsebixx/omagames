package com.godot.api.model;

import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDate;

/**
 * Entité représentant l'inventaire d'un joueur
 */
@Entity
@Table(name = "playerinventory")
@Data
@NoArgsConstructor
@AllArgsConstructor
@IdClass(PlayerInventoryId.class)
public class PlayerInventory {

    @Id
    @Column(name = "pi_player_id", length = 36)
    private String playerId;

    @Id
    @Column(name = "pi_item_id")
    private Integer itemId;

    @Column(name = "pi_acquired_date", nullable = false)
    private LocalDate acquiredDate;

    @PrePersist
    protected void onCreate() {
        if (acquiredDate == null) {
            acquiredDate = LocalDate.now();
        }
    }
}
