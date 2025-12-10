package com.godot.api.controller;

import com.godot.api.dto.ApiResponse;
import com.godot.api.model.PlayerInventory;
import com.godot.api.service.PlayerInventoryService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * Contrôleur REST pour la gestion de l'inventaire des joueurs
 */
@RestController
@RequestMapping("/api/inventory")
@RequiredArgsConstructor
public class PlayerInventoryController {

    private final PlayerInventoryService playerInventoryService;

    @PostMapping
    public ResponseEntity<ApiResponse<PlayerInventory>> addItemToInventory(
            @RequestParam String playerId,
            @RequestParam Integer itemId) {
        try {
            PlayerInventory inventory = playerInventoryService.addItemToInventory(playerId, itemId);
            return ResponseEntity.status(HttpStatus.CREATED)
                    .body(ApiResponse.success("Item ajouté à l'inventaire", inventory));
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.BAD_REQUEST)
                    .body(ApiResponse.error(e.getMessage()));
        }
    }

    @GetMapping("/player/{playerId}")
    public ResponseEntity<ApiResponse<List<PlayerInventory>>> getPlayerInventory(@PathVariable String playerId) {
        List<PlayerInventory> inventory = playerInventoryService.getPlayerInventory(playerId);
        return ResponseEntity.ok(ApiResponse.success(inventory));
    }

    @GetMapping("/player/{playerId}/has/{itemId}")
    public ResponseEntity<ApiResponse<Boolean>> playerHasItem(
            @PathVariable String playerId,
            @PathVariable Integer itemId) {
        boolean hasItem = playerInventoryService.playerHasItem(playerId, itemId);
        return ResponseEntity.ok(ApiResponse.success(hasItem));
    }

    @DeleteMapping("/player/{playerId}/item/{itemId}")
    public ResponseEntity<ApiResponse<Void>> removeItemFromInventory(
            @PathVariable String playerId,
            @PathVariable Integer itemId) {
        try {
            playerInventoryService.removeItemFromInventory(playerId, itemId);
            return ResponseEntity.ok(ApiResponse.success("Item retiré de l'inventaire", null));
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body(ApiResponse.error(e.getMessage()));
        }
    }
}
