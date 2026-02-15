package com.godot.api.model;

import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDate;
import java.util.UUID;

/**
 * Entité représentant une relation d'amitié dans la base de données
 */
@Entity
@Table(name = "friendship")
@Data
@NoArgsConstructor
@AllArgsConstructor
public class Friendship {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "id_friendship")
    private Integer idFriendship;

    @Column(name = "f_user_id_requester", nullable = false, length = 25)
    private UUID userIdRequester;

    @Column(name = "f_user_id_receiver", nullable = false, length = 25)
    private UUID userIdReceiver;

    @Column(name = "f_creationdate", nullable = false)
    private LocalDate creationDate;

    @Column(name = "f_acceptedate")
    private LocalDate acceptedDate;

    @Column(name = "f_status")
    private Integer status = 0;

    @Column(name = "f_blocked_by", length = 25)
    private UUID blockedBy;

    @PrePersist
    protected void onCreate() {
        if (creationDate == null) {
            creationDate = LocalDate.now();
        }
        if (status == null) {
            status = 0;
        }
    }
}
