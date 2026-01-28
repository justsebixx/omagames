package com.godot.api.service;

import com.godot.api.exception.ResourceNotFoundException;
import com.godot.api.model.Game;
import com.godot.api.repository.GameRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
@RequiredArgsConstructor
public class GameService {

    private final GameRepository gameRepository;

    @Transactional
    public Game createGame(Game game) {
        return gameRepository.save(game);
    }

    public List<Game> getAllGames() {
        return gameRepository.findAll();
    }

    public List<Game> getPlayableGames() {
        return gameRepository.findByPlayableTrue();
    }

    public Game getGameById(String idGames) {
        return gameRepository.findById(idGames)
                .orElseThrow(() -> new ResourceNotFoundException("Game non trouvé avec l'ID: " + idGames));
    }

    public Game getGameByName(String name) {
        return gameRepository.findByName(name)
                .orElseThrow(() -> new ResourceNotFoundException("Game non trouvé avec le nom: " + name));
    }

    public List<Game> getGamesByPlayerCount(Integer playerCount) {
        return gameRepository.findByMinPlayerLessThanEqualAndMaxPlayerGreaterThanEqual(playerCount, playerCount);
    }

    @Transactional
    public Game updateGame(String idGames, Game game) {
        Game existingGame = getGameById(idGames);
        
        if (game.getName() != null) {
            existingGame.setName(game.getName());
        }
        if (game.getDescription() != null) {
            existingGame.setDescription(game.getDescription());
        }
        if (game.getVersion() != null) {
            existingGame.setVersion(game.getVersion());
        }
        if (game.getMinPlayer() != null) {
            existingGame.setMinPlayer(game.getMinPlayer());
        }
        if (game.getMaxPlayer() != null) {
            existingGame.setMaxPlayer(game.getMaxPlayer());
        }
        if (game.getPlayable() != null) {
            existingGame.setPlayable(game.getPlayable());
        }
        
        return gameRepository.save(existingGame);
    }

    @Transactional
    public Game setGamePlayable(String idGames, Boolean playable) {
        Game game = getGameById(idGames);
        game.setPlayable(playable);
        return gameRepository.save(game);
    }

    @Transactional
    public void deleteGame(String idGames) {
        if (!gameRepository.existsById(idGames)) {
            throw new ResourceNotFoundException("Game non trouvé avec l'ID: " + idGames);
        }
        gameRepository.deleteById(idGames);
    }
}
