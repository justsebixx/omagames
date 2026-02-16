package com.godot.api.service;

import com.godot.api.exception.DuplicateResourceException;
import com.godot.api.exception.ResourceNotFoundException;
import com.godot.api.model.Friendship;
import com.godot.api.repository.FriendshipRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

@Service
@RequiredArgsConstructor
public class FriendshipService {

    private final FriendshipRepository friendshipRepository;

    @Transactional
    public Friendship createFriendshipRequest(UUID userIdRequester, UUID userIdReceiver) {
        if (userIdRequester.equals(userIdReceiver)) {
            throw new IllegalArgumentException("Un utilisateur ne peut pas s'ajouter lui-même comme ami");
        }

        // Vérifier si un blocage existe entre les deux utilisateurs
        List<Friendship> blocked = friendshipRepository.findBlockedBetweenUsers(userIdRequester, userIdReceiver);
        if (!blocked.isEmpty()) {
            throw new IllegalArgumentException("Impossible d'envoyer une demande d'amitié : un blocage existe entre ces utilisateurs");
        }

        if (friendshipRepository.existsByUserIdRequesterAndUserIdReceiver(userIdRequester, userIdReceiver) ||
                friendshipRepository.existsByUserIdRequesterAndUserIdReceiver(userIdReceiver, userIdRequester)) {
            throw new DuplicateResourceException("Une demande d'amitié existe déjà entre ces utilisateurs");
        }

        Friendship friendship = new Friendship();
        friendship.setUserIdRequester(userIdRequester);
        friendship.setUserIdReceiver(userIdReceiver);
        friendship.setStatus(0);
        return friendshipRepository.save(friendship);
    }

    @Transactional
    public Friendship acceptFriendship(Integer idFriendship) {
        Friendship friendship = friendshipRepository.findById(idFriendship)
                .orElseThrow(() -> new ResourceNotFoundException("Demande d'amitié non trouvée avec l'ID: " + idFriendship));

        if (friendship.getStatus() != 0) {
            throw new IllegalArgumentException("Cette demande d'amitié n'est pas en attente");
        }

        friendship.setStatus(1);
        friendship.setAcceptedDate(LocalDate.now());
        return friendshipRepository.save(friendship);
    }

    @Transactional
    public Friendship blockUser(Integer idFriendship, UUID blockerUserId) {
        Friendship friendship = friendshipRepository.findById(idFriendship)
                .orElseThrow(() -> new ResourceNotFoundException("Demande d'amitié non trouvée avec l'ID: " + idFriendship));
        
        friendship.setStatus(2); // 2 = blocked
        friendship.setBlockedBy(blockerUserId);
        return friendshipRepository.save(friendship);
    }

    public List<Friendship> getBlockedUsers(UUID userId) {
        return friendshipRepository.findBlockedByUser(userId);
    }

    public boolean isBlockedBetween(UUID userId1, UUID userId2) {
        return !friendshipRepository.findBlockedBetweenUsers(userId1, userId2).isEmpty();
    }

    public List<Friendship> getFriendshipsSent(UUID userId) {
        return friendshipRepository.findByUserIdRequester(userId);
    }

    public List<Friendship> getFriendshipsReceived(UUID userId) {
        return friendshipRepository.findByUserIdReceiver(userId);
    }

    public List<Friendship> getAcceptedFriendships(UUID userId) {
        return friendshipRepository.findAcceptedFriendshipsByUserId(userId);
    }

    public List<Friendship> getPendingRequests(UUID userId) {
        return friendshipRepository.findPendingFriendshipRequests(userId);
    }

    public List<Friendship> getSentPendingRequests(UUID userId) {
        return friendshipRepository.findSentPendingRequests(userId);
    }

    public List<Friendship> getBlockedUsers(UUID userId) {
        return friendshipRepository.findBlockedFriendships(userId);
    }

    @Transactional
    public void deleteFriendship(Integer idFriendship) {
        if (!friendshipRepository.existsById(idFriendship)) {
            throw new ResourceNotFoundException("Demande d'amitié non trouvée avec l'ID: " + idFriendship);
        }
        friendshipRepository.deleteById(idFriendship);
    }
}