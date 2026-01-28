package com.godot.api.controller;

import com.godot.api.dto.ApiResponse;
import com.godot.api.model.Item;
import com.godot.api.service.ItemService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * Contrôleur REST pour la gestion des items
 */
@RestController
@RequestMapping("/api/items")
@RequiredArgsConstructor
public class ItemController {

    private final ItemService itemService;

    @PostMapping
    public ResponseEntity<ApiResponse<Item>> createItem(@RequestBody Item item) {
        try {
            Item created = itemService.createItem(item);
            return ResponseEntity.status(HttpStatus.CREATED)
                    .body(ApiResponse.success("Item créé", created));
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.BAD_REQUEST)
                    .body(ApiResponse.error(e.getMessage()));
        }
    }

    @GetMapping
    public ResponseEntity<ApiResponse<List<Item>>> getAllItems() {
        List<Item> items = itemService.getAllItems();
        return ResponseEntity.ok(ApiResponse.success(items));
    }

    @GetMapping("/active")
    public ResponseEntity<ApiResponse<List<Item>>> getActiveItems() {
        List<Item> items = itemService.getActiveItems();
        return ResponseEntity.ok(ApiResponse.success(items));
    }

    @GetMapping("/{idItem}")
    public ResponseEntity<ApiResponse<Item>> getItemById(@PathVariable Integer idItem) {
        try {
            Item item = itemService.getItemById(idItem);
            return ResponseEntity.ok(ApiResponse.success(item));
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body(ApiResponse.error(e.getMessage()));
        }
    }

    @GetMapping("/game/{idGame}")
    public ResponseEntity<ApiResponse<List<Item>>> getItemsByGame(@PathVariable String idGame) {
        List<Item> items = itemService.getItemsByGame(idGame);
        return ResponseEntity.ok(ApiResponse.success(items));
    }

    @GetMapping("/game/{idGame}/active")
    public ResponseEntity<ApiResponse<List<Item>>> getActiveItemsByGame(@PathVariable String idGame) {
        List<Item> items = itemService.getActiveItemsByGame(idGame);
        return ResponseEntity.ok(ApiResponse.success(items));
    }

    @GetMapping("/price/{maxPrice}")
    public ResponseEntity<ApiResponse<List<Item>>> getItemsByMaxPrice(@PathVariable Double maxPrice) {
        List<Item> items = itemService.getItemsByMaxPrice(maxPrice);
        return ResponseEntity.ok(ApiResponse.success(items));
    }

    @GetMapping("/search")
    public ResponseEntity<ApiResponse<List<Item>>> searchItems(@RequestParam String name) {
        List<Item> items = itemService.searchItemsByName(name);
        return ResponseEntity.ok(ApiResponse.success(items));
    }

    @PutMapping("/{idItem}")
    public ResponseEntity<ApiResponse<Item>> updateItem(
            @PathVariable Integer idItem,
            @RequestBody Item item) {
        try {
            Item updated = itemService.updateItem(idItem, item);
            return ResponseEntity.ok(ApiResponse.success("Item mis à jour", updated));
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body(ApiResponse.error(e.getMessage()));
        }
    }

    @PutMapping("/{idItem}/active")
    public ResponseEntity<ApiResponse<Item>> setItemActive(
            @PathVariable Integer idItem,
            @RequestParam Boolean isActive) {
        try {
            Item updated = itemService.setItemActive(idItem, isActive);
            return ResponseEntity.ok(ApiResponse.success("Statut de l'item mis à jour", updated));
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body(ApiResponse.error(e.getMessage()));
        }
    }

    @DeleteMapping("/{idItem}")
    public ResponseEntity<ApiResponse<Void>> deleteItem(@PathVariable Integer idItem) {
        try {
            itemService.deleteItem(idItem);
            return ResponseEntity.ok(ApiResponse.success("Item supprimé", null));
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body(ApiResponse.error(e.getMessage()));
        }
    }
}
