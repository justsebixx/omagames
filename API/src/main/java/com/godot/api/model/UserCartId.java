package com.godot.api.model;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.io.Serializable;

/**
 * Classe de clé pour UserCart
 */
@Data
@NoArgsConstructor
@AllArgsConstructor
public class UserCartId implements Serializable {
    private String userId;
    private Integer itemId;
}
