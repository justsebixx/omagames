package com.godot.api.service;

import com.godot.api.exception.DuplicateResourceException;
import com.godot.api.exception.ResourceNotFoundException;
import com.godot.api.model.PlayerEntity;
import com.godot.api.repository.PlayerEntityRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.UUID;

@Service
@RequiredArgsConstructor
public class PlayerEntityService {

    private final PlayerEntityRepository playerEntityRepository;

    @Transactional
    public PlayerEntity createPlayer(PlayerEntity player) {
        if (playerEntityRepository.existsByUsername(player.getUsername())) {
            throw new DuplicateResourceException("Username déjà utilisé");
        }
        if (playerEntityRepository.existsByUserTag(player.getUserTag())) {
            throw new DuplicateResourceException("UserTag déjà utilisé");
        }
        if (playerEntityRepository.existsByUserId(player.getUserId())) {
            throw new DuplicateResourceException("Cet utilisateur a déjà un profil joueur");
        }
        return playerEntityRepository.save(player);
    }

    public List<PlayerEntity> getAllPlayers() {
        return playerEntityRepository.findAll();
    }

    public List<PlayerEntity> getPlayersInGame() {
        return playerEntityRepository.findByInGameTrue();
    }

    public PlayerEntity getPlayerById(UUID playerId) {
        return playerEntityRepository.findById(playerId)
                .orElseThrow(() -> new ResourceNotFoundException("Player non trouvé avec l'ID: " + playerId));
    }

    public PlayerEntity getPlayerByUsername(String username) {
        return playerEntityRepository.findByUsername(username)
                .orElseThrow(() -> new ResourceNotFoundException("Player non trouvé avec le username: " + username));
    }

    public PlayerEntity getPlayerByUserTag(String userTag) {
        return playerEntityRepository.findByUserTag(userTag)
                .orElseThrow(() -> new ResourceNotFoundException("Player non trouvé avec le userTag: " + userTag));
    }

    public PlayerEntity getPlayerByUserId(UUID userId) {
        return playerEntityRepository.findByUserId(userId)
                .orElseThrow(() -> new ResourceNotFoundException("Player non trouvé pour l'utilisateur: " + userId));
    }

    @Transactional
    public PlayerEntity updatePlayer(UUID playerId, PlayerEntity player) {
        PlayerEntity existingPlayer = getPlayerById(playerId);

        if (player.getUsername() != null && !player.getUsername().equals(existingPlayer.getUsername())) {
            if (playerEntityRepository.existsByUsername(player.getUsername())) {
                throw new DuplicateResourceException("Username déjà utilisé");
            }
            existingPlayer.setUsername(player.getUsername());
        }
        if (player.getUserTag() != null && !player.getUserTag().equals(existingPlayer.getUserTag())) {
            if (playerEntityRepository.existsByUserTag(player.getUserTag())) {
                throw new DuplicateResourceException("UserTag déjà utilisé");
            }
            existingPlayer.setUserTag(player.getUserTag());
        }
        if (player.getInGame() != null) {
            existingPlayer.setInGame(player.getInGame());
        }
        if (player.getTotalPoints() != null) {
            existingPlayer.setTotalPoints(player.getTotalPoints());
        }
        if (player.getTotalScore() != null) {
            existingPlayer.setTotalScore(player.getTotalScore());
        }

        return playerEntityRepository.save(existingPlayer);
    }

    @Transactional
    public PlayerEntity setInGame(UUID playerId, Boolean inGame) {
        PlayerEntity player = getPlayerById(playerId);
        player.setInGame(inGame);
        return playerEntityRepository.save(player);
    }

    @Transactional
    public PlayerEntity deductPoints(UUID playerId, int amount) {
        PlayerEntity player = getPlayerById(playerId);
        int currentPoints = player.getTotalPoints() != null ? player.getTotalPoints() : 0;
        if (currentPoints < amount) {
            throw new IllegalArgumentException(
                    "Points insuffisants. Disponible: " + currentPoints + ", requis: " + amount);
        }
        player.setTotalPoints(currentPoints - amount);
        return playerEntityRepository.save(player);
    }

    @Transactional
    public void deletePlayer(UUID playerId) {
        if (!playerEntityRepository.existsById(playerId)) {
            throw new ResourceNotFoundException("Player non trouvé avec l'ID: " + playerId);
        }
        playerEntityRepository.deleteById(playerId);
    }
}
