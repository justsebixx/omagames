package com.godot.api.repository;

import com.godot.api.model.LeaderboardView;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface LeaderboardViewRepository extends JpaRepository<LeaderboardView, Long> {

    Page<LeaderboardView> findByGameIdOrderByRankPositionAsc(String gameId, Pageable pageable);

    List<LeaderboardView> findByUsernameContainingIgnoreCase(String username);
}