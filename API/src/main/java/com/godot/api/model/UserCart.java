package com.godot.api.model;

import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;

/**
 * Entité représentant le panier d'un utilisateur
 */
@Entity
@Table(name = "usercart")
@Data
@NoArgsConstructor
@AllArgsConstructor
@IdClass(UserCartId.class)
public class UserCart {

    @Id
    @Column(name = "uc_user_id", length = 25)
    private String userId;

    @Id
    @Column(name = "uc_item_id")
    private Integer itemId;

    @Column(name = "uc_added_date", nullable = false)
    private LocalDateTime addedDate;

    @Column(name = "uc_quantity", nullable = false)
    private Integer quantity = 1;

    @PrePersist
    protected void onCreate() {
        if (addedDate == null) {
            addedDate = LocalDateTime.now();
        }
        if (quantity == null) {
            quantity = 1;
        }
    }
}
