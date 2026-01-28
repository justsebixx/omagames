package com.godot.api.repository;

import com.godot.api.model.UserCart;
import com.godot.api.model.UserCartId;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface UserCartRepository extends JpaRepository<UserCart, UserCartId> {
    
    List<UserCart> findByUserId(String userId);
    
    @Query("SELECT SUM(uc.quantity) FROM UserCart uc WHERE uc.userId = :userId")
    Integer getTotalItemsInCart(@Param("userId") String userId);
    
    void deleteByUserId(String userId);
}
