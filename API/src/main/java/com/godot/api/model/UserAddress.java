package com.godot.api.model;

import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.UUID;

/**
 * Entité représentant l'adresse d'un utilisateur
 */
@Entity
@Table(name = "useraddress")
@Data
@NoArgsConstructor
@AllArgsConstructor
public class UserAddress {

    @Id
    @Column(name = "address_id")
    private Integer addressId;

    @Column(name = "ua_user_id", nullable = false, unique = true, length = 25)
    private UUID userId;

    @Column(name = "ua_path", length = 50)
    private String path;

    @Column(name = "ua_zipcode", length = 10)
    private String zipCode;

    @Column(name = "ua_city", length = 25)
    private String city;

    @Column(name = "ua_country", length = 25)
    private String country;
}
