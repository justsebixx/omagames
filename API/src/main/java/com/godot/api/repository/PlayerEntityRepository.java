package com.godot.api.repository;

import com.godot.api.model.PlayerEntity;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.Optional;
import java.util.List;
import java.util.UUID;

@Repository
public interface PlayerEntityRepository extends JpaRepository<PlayerEntity, UUID> {
    
    Optional<PlayerEntity> findByUsername(String username);
    
    Optional<PlayerEntity> findByUserTag(String userTag);
    
    Optional<PlayerEntity> findByUserId(UUID userId);
    
    List<PlayerEntity> findByInGameTrue();
    
    boolean existsByUsername(String username);
    
    boolean existsByUserTag(String userTag);
    
    boolean existsByUserId(UUID userId);
}
