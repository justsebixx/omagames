package com.godot.api.repository;

import com.godot.api.model.Item;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface ItemRepository extends JpaRepository<Item, Integer> {
    
    List<Item> findByIdGame(String idGame);
    
    List<Item> findByIsActiveTrue();
    
    List<Item> findByIdGameAndIsActiveTrue(String idGame);
    
    List<Item> findByPriceLessThanEqual(Double price);
    
    List<Item> findByNameContainingIgnoreCase(String name);
}
