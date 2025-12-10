package com.godot.api.repository;

import com.godot.api.model.Game;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface GameRepository extends JpaRepository<Game, String> {
    
    Optional<Game> findByName(String name);
    
    List<Game> findByPlayableTrue();
    
    List<Game> findByMinPlayerLessThanEqualAndMaxPlayerGreaterThanEqual(Integer minPlayer, Integer maxPlayer);
}
