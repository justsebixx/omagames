package com.godot.api.security;

import com.godot.api.model.Admin;
import com.godot.api.model.AdminRole;
import com.godot.api.model.Utilisateur;
import io.jsonwebtoken.Claims;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.SignatureAlgorithm;
import io.jsonwebtoken.security.Keys;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import javax.crypto.SecretKey;
import java.nio.charset.StandardCharsets;
import java.util.Date;
import java.util.HashMap;
import java.util.Map;
import java.util.UUID;

@Component
public class JwtUtil {

    private static final String EMAIL_CLAIM = "email";

    @Value("${jwt.secret:SuperSecretKeyForJwtTokenGenerationThatShouldBeAtLeast256BitsLongForHS256Algorithm}")
    private String secret;

    @Value("${jwt.expiration:86400000}")
    private Long expiration;

    private SecretKey getSigningKey() {
        return Keys.hmacShaKeyFor(secret.getBytes(StandardCharsets.UTF_8));
    }

    public String generateToken(Utilisateur utilisateur) {
        Map<String, Object> claims = new HashMap<>();
        claims.put("userId", utilisateur.getUserId().toString());
        claims.put(EMAIL_CLAIM, utilisateur.getEmail());
        claims.put("type", "USER");
        claims.put("firstName", utilisateur.getFirstName());
        claims.put("lastName", utilisateur.getLastName());
        
        return createToken(claims, utilisateur.getUserId().toString());
    }

    public String generateAdminToken(Admin admin) {
        Map<String, Object> claims = new HashMap<>();
        claims.put("adminId", admin.getAdminId().toString());
        claims.put(EMAIL_CLAIM, admin.getEmail());
        claims.put("type", "ADMIN");
        claims.put("role", admin.getRole().name());
        claims.put("firstName", admin.getFirstName());
        claims.put("lastName", admin.getLastName());
        
        return createToken(claims, admin.getAdminId().toString());
    }

    private String createToken(Map<String, Object> claims, String subject) {
        Date now = new Date();
        Date expiryDate = new Date(now.getTime() + expiration);

        return Jwts.builder()
                .setClaims(claims)
                .setSubject(subject)
                .setIssuedAt(now)
                .setExpiration(expiryDate)
                .signWith(getSigningKey(), SignatureAlgorithm.HS256)
                .compact();
    }

    public Claims extractClaims(String token) {
        return Jwts.parser()
                .verifyWith(getSigningKey())
                .build()
                .parseSignedClaims(token)
                .getPayload();
    }

    public UUID extractUserId(String token) {
        Claims claims = extractClaims(token);
        String userId = claims.get("userId", String.class);
        return userId != null ? UUID.fromString(userId) : null;
    }

    public UUID extractAdminId(String token) {
        Claims claims = extractClaims(token);
        String adminId = claims.get("adminId", String.class);
        return adminId != null ? UUID.fromString(adminId) : null;
    }

    public String extractEmail(String token) {
        return extractClaims(token).get(EMAIL_CLAIM, String.class);
    }

    public String extractType(String token) {
        return extractClaims(token).get("type", String.class);
    }

    public AdminRole extractAdminRole(String token) {
        String role = extractClaims(token).get("role", String.class);
        return role != null ? AdminRole.valueOf(role) : null;
    }

    public Date extractExpiration(String token) {
        return extractClaims(token).getExpiration();
    }

    public boolean isTokenExpired(String token) {
        return extractExpiration(token).before(new Date());
    }

    public boolean validateToken(String token) {
        try {
            return !isTokenExpired(token);
        } catch (Exception e) {
            return false;
        }
    }

    public boolean isAdminToken(String token) {
        return "ADMIN".equals(extractType(token));
    }

    public boolean isUserToken(String token) {
        return "USER".equals(extractType(token));
    }

    public boolean hasRole(String token, AdminRole requiredRole) {
        if (!isAdminToken(token)) {
            return false;
        }
        
        AdminRole role = extractAdminRole(token);
        if (role == null) {
            return false;
        }

        if (role == AdminRole.SUPER_ADMIN) {
            return true;
        }

        return role == requiredRole;
    }
}
