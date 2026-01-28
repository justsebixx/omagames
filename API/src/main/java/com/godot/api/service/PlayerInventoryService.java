package com.godot.api.service;

import com.godot.api.exception.DuplicateResourceException;
import com.godot.api.exception.ResourceNotFoundException;
import com.godot.api.model.PlayerInventory;
import com.godot.api.model.PlayerInventoryId;
import com.godot.api.repository.PlayerInventoryRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
@RequiredArgsConstructor
public class PlayerInventoryService {

    private final PlayerInventoryRepository playerInventoryRepository;

    @Transactional
    public PlayerInventory addItemToInventory(String playerId, Integer itemId) {
        if (playerInventoryRepository.existsByPlayerIdAndItemId(playerId, itemId)) {
            throw new DuplicateResourceException("Le joueur possède déjà cet item");
        }
        
        PlayerInventory inventory = new PlayerInventory();
        inventory.setPlayerId(playerId);
        inventory.setItemId(itemId);
        return playerInventoryRepository.save(inventory);
    }

    public List<PlayerInventory> getPlayerInventory(String playerId) {
        return playerInventoryRepository.findByPlayerId(playerId);
    }

    public boolean playerHasItem(String playerId, Integer itemId) {
        return playerInventoryRepository.existsByPlayerIdAndItemId(playerId, itemId);
    }

    @Transactional
    public void removeItemFromInventory(String playerId, Integer itemId) {
        PlayerInventoryId id = new PlayerInventoryId(playerId, itemId);
        if (!playerInventoryRepository.existsById(id)) {
            throw new ResourceNotFoundException("Item non trouvé dans l'inventaire");
        }
        playerInventoryRepository.deleteById(id);
    }
}
