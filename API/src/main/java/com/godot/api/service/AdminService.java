package com.godot.api.service;

import com.godot.api.exception.DuplicateResourceException;
import com.godot.api.exception.InvalidCredentialsException;
import com.godot.api.exception.ResourceNotFoundException;
import com.godot.api.model.Admin;
import com.godot.api.repository.AdminRepository;
import com.godot.api.security.JwtUtil;
import lombok.RequiredArgsConstructor;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.List;
import java.util.UUID;

@Service
@RequiredArgsConstructor
public class AdminService {

    private final AdminRepository adminRepository;
    private final PasswordEncoder passwordEncoder;
    private final JwtUtil jwtUtil;

    public String authenticate(String email, String password) {
        Admin admin = adminRepository.findByEmail(email)
                .orElseThrow(() -> new InvalidCredentialsException("Identifiants incorrects"));

        if (!passwordEncoder.matches(password, admin.getPassword())) {
            throw new InvalidCredentialsException("Identifiants incorrects");
        }

        if (!Boolean.TRUE.equals(admin.getIsActive())) {
            throw new InvalidCredentialsException("Ce compte est désactivé");
        }

        admin.setLastLogin(LocalDateTime.now());
        adminRepository.save(admin);
        
        return jwtUtil.generateAdminToken(admin);
    }

    @Transactional
    public Admin createAdmin(Admin admin) {
        if (adminRepository.existsByEmail(admin.getEmail())) {
            throw new DuplicateResourceException("Email déjà utilisé");
        }
        admin.setPassword(passwordEncoder.encode(admin.getPassword()));
        return adminRepository.save(admin);
    }

    public List<Admin> getAllAdmins() {
        return adminRepository.findAll();
    }

    @Transactional
    public void deleteAdmin(UUID adminId) {
        if (!adminRepository.existsById(adminId)) {
            throw new ResourceNotFoundException("Admin introuvable");
        }
        adminRepository.deleteById(adminId);
    }
}