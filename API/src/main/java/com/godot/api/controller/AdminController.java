package com.godot.api.controller;

import com.godot.api.dto.ApiResponse;
import com.godot.api.model.Admin;
import com.godot.api.model.AdminRole;
import com.godot.api.security.annotation.RequireAdmin;
import com.godot.api.security.annotation.RequireRole;
import com.godot.api.service.AdminService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;

@RestController
@RequestMapping("/api/admin")
@RequiredArgsConstructor
public class AdminController {

    private final AdminService adminService;

    /**
     * endpoint public pour login admin
     */
    @PostMapping("/login")
    public ResponseEntity<ApiResponse<Map<String, Object>>> login(@RequestBody Map<String, String> credentials) {
        try {
            String email = credentials.get("email");
            String password = credentials.get("password");

            String token = adminService.authenticate(email, password);

            Map<String, Object> response = new HashMap<>();
            response.put("token", token);
            response.put("type", "ADMIN");

            return ResponseEntity.ok(ApiResponse.success("Connexion réussie", response));
        } catch (Exception e) {
            return ResponseEntity.status(401).body(ApiResponse.error(e.getMessage()));
        }
    }

    @PostMapping
    @RequireRole(AdminRole.SUPER_ADMIN)
    public ResponseEntity<ApiResponse<Admin>> createAdmin(@RequestBody Admin admin) {
        try {
            Admin created = adminService.createAdmin(admin);
            created.setPassword(null);
            return ResponseEntity.ok(ApiResponse.success("Admin créé avec succès", created));
        } catch (Exception e) {
            return ResponseEntity.status(400).body(ApiResponse.error(e.getMessage()));
        }
    }

    @GetMapping
    @RequireAdmin
    public ResponseEntity<ApiResponse<List<Admin>>> getAllAdmins() {
        List<Admin> admins = adminService.getAllAdmins();
        admins.forEach(a -> a.setPassword(null));

        return ResponseEntity.ok(ApiResponse.success(admins));
    }

    @DeleteMapping("/{adminId}")
    @RequireRole(AdminRole.SUPER_ADMIN)
    public ResponseEntity<ApiResponse<Void>> deleteAdmin(@PathVariable UUID adminId) {
        try {
            adminService.deleteAdmin(adminId);
            return ResponseEntity.ok(ApiResponse.success("Admin supprimé", null));
        } catch (Exception e) {
            return ResponseEntity.status(404).body(ApiResponse.error(e.getMessage()));
        }
    }
}
