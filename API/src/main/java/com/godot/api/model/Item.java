package com.godot.api.model;

import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * Entité représentant un item dans la base de données
 */
@Entity
@Table(name = "items")
@Data
@NoArgsConstructor
@AllArgsConstructor
public class Item {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "id_item")
    private Integer idItem;

    @Column(name = "i_name", nullable = false, length = 50)
    private String name;

    @Column(name = "i_idgame", length = 25)
    private String idGame;

    @Column(name = "i_desc", nullable = false, length = 200)
    private String description;

    @Column(name = "i_pic", nullable = false)
    private byte[] picture;

    @Column(name = "i_price", nullable = false)
    private Double price = 0.0;

    @Column(name = "i_isactive", nullable = false)
    private Boolean isActive = true;

    @PrePersist
    protected void onCreate() {
        if (price == null) {
            price = 0.0;
        }
        if (isActive == null) {
            isActive = true;
        }
    }
}
