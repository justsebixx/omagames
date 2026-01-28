package com.godot.api.controller;

import com.godot.api.dto.ApiResponse;
import com.godot.api.model.Game;
import com.godot.api.service.GameService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * Contrôleur REST pour la gestion des jeux
 */
@RestController
@RequestMapping("/api/games")
@RequiredArgsConstructor
public class GameController {

    private final GameService gameService;

    @PostMapping
    public ResponseEntity<ApiResponse<Game>> createGame(@RequestBody Game game) {
        try {
            Game created = gameService.createGame(game);
            return ResponseEntity.status(HttpStatus.CREATED)
                    .body(ApiResponse.success("Jeu créé", created));
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.BAD_REQUEST)
                    .body(ApiResponse.error(e.getMessage()));
        }
    }

    @GetMapping
    public ResponseEntity<ApiResponse<List<Game>>> getAllGames() {
        List<Game> games = gameService.getAllGames();
        return ResponseEntity.ok(ApiResponse.success(games));
    }

    @GetMapping("/playable")
    public ResponseEntity<ApiResponse<List<Game>>> getPlayableGames() {
        List<Game> games = gameService.getPlayableGames();
        return ResponseEntity.ok(ApiResponse.success(games));
    }

    @GetMapping("/{idGames}")
    public ResponseEntity<ApiResponse<Game>> getGameById(@PathVariable String idGames) {
        try {
            Game game = gameService.getGameById(idGames);
            return ResponseEntity.ok(ApiResponse.success(game));
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body(ApiResponse.error(e.getMessage()));
        }
    }

    @GetMapping("/name/{name}")
    public ResponseEntity<ApiResponse<Game>> getGameByName(@PathVariable String name) {
        try {
            Game game = gameService.getGameByName(name);
            return ResponseEntity.ok(ApiResponse.success(game));
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body(ApiResponse.error(e.getMessage()));
        }
    }

    @GetMapping("/players/{playerCount}")
    public ResponseEntity<ApiResponse<List<Game>>> getGamesByPlayerCount(@PathVariable Integer playerCount) {
        List<Game> games = gameService.getGamesByPlayerCount(playerCount);
        return ResponseEntity.ok(ApiResponse.success(games));
    }

    @PutMapping("/{idGames}")
    public ResponseEntity<ApiResponse<Game>> updateGame(
            @PathVariable String idGames,
            @RequestBody Game game) {
        try {
            Game updated = gameService.updateGame(idGames, game);
            return ResponseEntity.ok(ApiResponse.success("Jeu mis à jour", updated));
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body(ApiResponse.error(e.getMessage()));
        }
    }

    @PutMapping("/{idGames}/playable")
    public ResponseEntity<ApiResponse<Game>> setGamePlayable(
            @PathVariable String idGames,
            @RequestParam Boolean playable) {
        try {
            Game updated = gameService.setGamePlayable(idGames, playable);
            return ResponseEntity.ok(ApiResponse.success("Statut du jeu mis à jour", updated));
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body(ApiResponse.error(e.getMessage()));
        }
    }

    @DeleteMapping("/{idGames}")
    public ResponseEntity<ApiResponse<Void>> deleteGame(@PathVariable String idGames) {
        try {
            gameService.deleteGame(idGames);
            return ResponseEntity.ok(ApiResponse.success("Jeu supprimé", null));
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body(ApiResponse.error(e.getMessage()));
        }
    }
}
