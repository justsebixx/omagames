package com.godot.api.controller;

import com.godot.api.dto.ApiResponse;
import com.godot.api.model.LeaderboardView;
import com.godot.api.repository.LeaderboardViewRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/dashboard")
@RequiredArgsConstructor
public class LeaderboardViewController {

    private final LeaderboardViewRepository leaderboardRepository;

    @GetMapping("/leaderboard/{gameId}")
    public ResponseEntity<ApiResponse<Page<LeaderboardView>>> getSqlLeaderboard(
            @PathVariable String gameId,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "50") int size) {

        Page<LeaderboardView> leaderboard = leaderboardRepository.findByGameIdOrderByRankPositionAsc(
                gameId,
                PageRequest.of(page, size)
        );

        return ResponseEntity.ok(ApiResponse.success(leaderboard));
    }

    @GetMapping("/leaderboard/search")
    public ResponseEntity<ApiResponse<Iterable<LeaderboardView>>> searchPlayerInLeaderboard(
            @RequestParam String username) {

        return ResponseEntity.ok(ApiResponse.success(
                leaderboardRepository.findByUsernameContainingIgnoreCase(username)
        ));
    }
}