package com.godot.api.repository;

import com.godot.api.model.UserAddress;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.Optional;
import java.util.UUID;

@Repository
public interface UserAddressRepository extends JpaRepository<UserAddress, Integer> {
    
    Optional<UserAddress> findByUserId(UUID userId);
    
    void deleteByUserId(UUID userId);
}
