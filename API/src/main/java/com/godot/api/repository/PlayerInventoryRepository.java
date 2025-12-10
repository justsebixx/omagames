package com.godot.api.repository;

import com.godot.api.model.PlayerInventory;
import com.godot.api.model.PlayerInventoryId;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface PlayerInventoryRepository extends JpaRepository<PlayerInventory, PlayerInventoryId> {
    
    List<PlayerInventory> findByPlayerId(String playerId);
    
    List<PlayerInventory> findByItemId(Integer itemId);
    
    boolean existsByPlayerIdAndItemId(String playerId, Integer itemId);
}
