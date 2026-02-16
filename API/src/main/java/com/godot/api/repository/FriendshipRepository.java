package com.godot.api.repository;

import com.godot.api.model.Friendship;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.UUID;

@Repository
public interface FriendshipRepository extends JpaRepository<Friendship, Integer> {
    
    @Query("SELECT f FROM Friendship f WHERE f.userIdRequester = :userId AND f.status != 2")
    List<Friendship> findByUserIdRequester(@Param("userId") UUID userId);
    
    @Query("SELECT f FROM Friendship f WHERE f.userIdReceiver = :userId AND f.status != 2")
    List<Friendship> findByUserIdReceiver(@Param("userId") UUID userId);

    @Query("SELECT f FROM Friendship f WHERE (f.userIdRequester = :userId OR f.userIdReceiver = :userId) AND f.status = 1")
    List<Friendship> findAcceptedFriendshipsByUserId(@Param("userId") UUID userId);
    
    @Query("SELECT f FROM Friendship f WHERE f.userIdReceiver = :userId AND f.status = 0")
    List<Friendship> findPendingFriendshipRequests(@Param("userId") UUID userId);
    
    @Query("SELECT f FROM Friendship f WHERE f.userIdRequester = :userId AND f.status = 0")
    List<Friendship> findSentPendingRequests(@Param("userId") UUID userId);

    @Query("SELECT f FROM Friendship f WHERE f.blockedBy = :userId AND f.status = 2")
    List<Friendship> findBlockedByUser(@Param("userId") UUID userId);

    @Query("SELECT f FROM Friendship f WHERE ((f.userIdRequester = :userId1 AND f.userIdReceiver = :userId2) OR (f.userIdRequester = :userId2 AND f.userIdReceiver = :userId1)) AND f.status = 2")
    List<Friendship> findBlockedBetweenUsers(@Param("userId1") UUID userId1, @Param("userId2") UUID userId2);
    
    boolean existsByUserIdRequesterAndUserIdReceiver(UUID userIdRequester, UUID userIdReceiver);
}
