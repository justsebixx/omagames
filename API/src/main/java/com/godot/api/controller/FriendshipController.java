package com.godot.api.controller;

import com.godot.api.dto.ApiResponse;
import com.godot.api.model.Friendship;
import com.godot.api.service.FriendshipService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.UUID;

/**
 * Contrôleur REST pour la gestion des amitiés
 */
@RestController
@RequestMapping("/api/friendships")
@RequiredArgsConstructor
public class FriendshipController {

    private final FriendshipService friendshipService;

    @PostMapping
    public ResponseEntity<ApiResponse<Friendship>> createFriendshipRequest(
            @RequestParam UUID userIdRequester,
            @RequestParam UUID userIdReceiver) {
        try {
            Friendship friendship = friendshipService.createFriendshipRequest(userIdRequester, userIdReceiver);
            return ResponseEntity.status(HttpStatus.CREATED)
                    .body(ApiResponse.success("Demande d'amitié envoyée", friendship));
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.BAD_REQUEST)
                    .body(ApiResponse.error(e.getMessage()));
        }
    }

    @PutMapping("/{idFriendship}/accept")
    public ResponseEntity<ApiResponse<Friendship>> acceptFriendship(@PathVariable Integer idFriendship) {
        try {
            Friendship friendship = friendshipService.acceptFriendship(idFriendship);
            return ResponseEntity.ok(ApiResponse.success("Demande d'amitié acceptée", friendship));
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body(ApiResponse.error(e.getMessage()));
        }
    }

    @PutMapping("/{idFriendship}/block")
    public ResponseEntity<ApiResponse<Friendship>> blockUser(
            @PathVariable Integer idFriendship,
            @RequestParam UUID blockerUserId) {
        try {
            Friendship friendship = friendshipService.blockUser(idFriendship, blockerUserId);
            return ResponseEntity.ok(ApiResponse.success("Utilisateur bloqué", friendship));
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body(ApiResponse.error(e.getMessage()));
        }
    }

    @GetMapping("/blocked/{userId}")
    public ResponseEntity<ApiResponse<List<Friendship>>> getBlockedUsers(@PathVariable UUID userId) {
        List<Friendship> friendships = friendshipService.getBlockedUsers(userId);
        return ResponseEntity.ok(ApiResponse.success(friendships));
    }

    @GetMapping("/is-blocked")
    public ResponseEntity<ApiResponse<Boolean>> isBlocked(
            @RequestParam UUID userId1,
            @RequestParam UUID userId2) {
        boolean blocked = friendshipService.isBlockedBetween(userId1, userId2);
        return ResponseEntity.ok(ApiResponse.success(blocked));
    }

    @GetMapping("/sent/{userId}")
    public ResponseEntity<ApiResponse<List<Friendship>>> getFriendshipsSent(@PathVariable UUID userId) {
        List<Friendship> friendships = friendshipService.getFriendshipsSent(userId);
        return ResponseEntity.ok(ApiResponse.success(friendships));
    }

    @GetMapping("/received/{userId}")
    public ResponseEntity<ApiResponse<List<Friendship>>> getFriendshipsReceived(@PathVariable UUID userId) {
        List<Friendship> friendships = friendshipService.getFriendshipsReceived(userId);
        return ResponseEntity.ok(ApiResponse.success(friendships));
    }

    @GetMapping("/accepted/{userId}")
    public ResponseEntity<ApiResponse<List<Friendship>>> getAcceptedFriendships(@PathVariable UUID userId) {
        List<Friendship> friendships = friendshipService.getAcceptedFriendships(userId);
        return ResponseEntity.ok(ApiResponse.success(friendships));
    }

    @GetMapping("/pending/{userId}")
    public ResponseEntity<ApiResponse<List<Friendship>>> getPendingRequests(@PathVariable UUID userId) {
        List<Friendship> friendships = friendshipService.getPendingRequests(userId);
        return ResponseEntity.ok(ApiResponse.success(friendships));
    }

    @GetMapping("/sent-pending/{userId}")
    public ResponseEntity<ApiResponse<List<Friendship>>> getSentPendingRequests(@PathVariable UUID userId) {
        List<Friendship> friendships = friendshipService.getSentPendingRequests(userId);
        return ResponseEntity.ok(ApiResponse.success(friendships));
    }

    @GetMapping("/blocked/{userId}")
    public ResponseEntity<ApiResponse<List<Friendship>>> getBlockedUsers(@PathVariable UUID userId) {
        List<Friendship> friendships = friendshipService.getBlockedUsers(userId);
        return ResponseEntity.ok(ApiResponse.success(friendships));
    }

    @DeleteMapping("/{idFriendship}")
    public ResponseEntity<ApiResponse<Void>> deleteFriendship(@PathVariable Integer idFriendship) {
        try {
            friendshipService.deleteFriendship(idFriendship);
            return ResponseEntity.ok(ApiResponse.success("Amitié supprimée", null));
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body(ApiResponse.error(e.getMessage()));
        }
    }
}