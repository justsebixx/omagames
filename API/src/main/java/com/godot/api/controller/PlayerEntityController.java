package com.godot.api.controller;

import com.godot.api.dto.ApiResponse;
import com.godot.api.model.PlayerEntity;
import com.godot.api.service.PlayerEntityService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.UUID;

/**
 * Contrôleur REST pour la gestion des joueurs
 */
@RestController
@RequestMapping("/api/players")
@RequiredArgsConstructor
public class PlayerEntityController {

    private final PlayerEntityService playerEntityService;

    @PostMapping
    public ResponseEntity<ApiResponse<PlayerEntity>> createPlayer(@RequestBody PlayerEntity player) {
        try {
            PlayerEntity created = playerEntityService.createPlayer(player);
            return ResponseEntity.status(HttpStatus.CREATED)
                    .body(ApiResponse.success("Player créé", created));
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.BAD_REQUEST)
                    .body(ApiResponse.error(e.getMessage()));
        }
    }

    @GetMapping
    public ResponseEntity<ApiResponse<List<PlayerEntity>>> getAllPlayers() {
        List<PlayerEntity> players = playerEntityService.getAllPlayers();
        return ResponseEntity.ok(ApiResponse.success(players));
    }

    @GetMapping("/ingame")
    public ResponseEntity<ApiResponse<List<PlayerEntity>>> getPlayersInGame() {
        List<PlayerEntity> players = playerEntityService.getPlayersInGame();
        return ResponseEntity.ok(ApiResponse.success(players));
    }

    @GetMapping("/{playerId}")
    public ResponseEntity<ApiResponse<PlayerEntity>> getPlayerById(@PathVariable UUID playerId) {
        try {
            PlayerEntity player = playerEntityService.getPlayerById(playerId);
            return ResponseEntity.ok(ApiResponse.success(player));
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body(ApiResponse.error(e.getMessage()));
        }
    }

    @GetMapping("/username/{username}")
    public ResponseEntity<ApiResponse<PlayerEntity>> getPlayerByUsername(@PathVariable String username) {
        try {
            PlayerEntity player = playerEntityService.getPlayerByUsername(username);
            return ResponseEntity.ok(ApiResponse.success(player));
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body(ApiResponse.error(e.getMessage()));
        }
    }

    @GetMapping("/usertag/{userTag}")
    public ResponseEntity<ApiResponse<PlayerEntity>> getPlayerByUserTag(@PathVariable String userTag) {
        try {
            PlayerEntity player = playerEntityService.getPlayerByUserTag(userTag);
            return ResponseEntity.ok(ApiResponse.success(player));
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body(ApiResponse.error(e.getMessage()));
        }
    }

    @GetMapping("/user/{userId}")
    public ResponseEntity<ApiResponse<PlayerEntity>> getPlayerByUserId(@PathVariable UUID userId) {
        try {
            PlayerEntity player = playerEntityService.getPlayerByUserId(userId);
            return ResponseEntity.ok(ApiResponse.success(player));
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body(ApiResponse.error(e.getMessage()));
        }
    }

    @PutMapping("/{playerId}")
    public ResponseEntity<ApiResponse<PlayerEntity>> updatePlayer(
            @PathVariable UUID playerId,
            @RequestBody PlayerEntity player) {
        try {
            PlayerEntity updated = playerEntityService.updatePlayer(playerId, player);
            return ResponseEntity.ok(ApiResponse.success("Player mis à jour", updated));
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.BAD_REQUEST)
                    .body(ApiResponse.error(e.getMessage()));
        }
    }

    @PutMapping("/{playerId}/ingame")
    public ResponseEntity<ApiResponse<PlayerEntity>> setInGame(
            @PathVariable UUID playerId,
            @RequestParam Boolean inGame) {
        try {
            PlayerEntity updated = playerEntityService.setInGame(playerId, inGame);
            return ResponseEntity.ok(ApiResponse.success("Statut mis à jour", updated));
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body(ApiResponse.error(e.getMessage()));
        }
    }

    @PutMapping("/{playerId}/deduct-points")
    public ResponseEntity<ApiResponse<PlayerEntity>> deductPoints(
            @PathVariable UUID playerId,
            @RequestParam int amount) {
        try {
            PlayerEntity updated = playerEntityService.deductPoints(playerId, amount);
            return ResponseEntity.ok(ApiResponse.success("Points déduits", updated));
        } catch (IllegalArgumentException e) {
            return ResponseEntity.status(HttpStatus.BAD_REQUEST)
                    .body(ApiResponse.error(e.getMessage()));
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body(ApiResponse.error(e.getMessage()));
        }
    }

    @DeleteMapping("/{playerId}")
    public ResponseEntity<ApiResponse<Void>> deletePlayer(@PathVariable UUID playerId) {
        try {
            playerEntityService.deletePlayer(playerId);
            return ResponseEntity.ok(ApiResponse.success("Player supprimé", null));
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body(ApiResponse.error(e.getMessage()));
        }
    }
}
