package com.godot.api.security;

import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;
import java.util.ArrayList;
import java.util.List;

@Component
public class JwtAuthenticationFilter extends OncePerRequestFilter {

    private final JwtUtil jwtUtil;

    public JwtAuthenticationFilter(JwtUtil jwtUtil) {
        this.jwtUtil = jwtUtil;
    }

    @Override
    protected void doFilterInternal(HttpServletRequest request, 
                                    HttpServletResponse response, 
                                    FilterChain filterChain) throws ServletException, IOException {
        
        String authHeader = request.getHeader("Authorization");
        
        if (authHeader != null && authHeader.startsWith("Bearer ")) {
            String token = authHeader.substring(7);
            
            try {
                if (jwtUtil.validateToken(token)) {
                    String type = jwtUtil.extractType(token);
                    String email = jwtUtil.extractEmail(token);
                    
                    List<SimpleGrantedAuthority> authorities = new ArrayList<>();
                    
                    if ("ADMIN".equals(type)) {
                        var role = jwtUtil.extractAdminRole(token);
                        authorities.add(new SimpleGrantedAuthority("ROLE_ADMIN"));
                        authorities.add(new SimpleGrantedAuthority("ROLE_" + role.name()));
                        
                        request.setAttribute("adminId", jwtUtil.extractAdminId(token));
                        request.setAttribute("adminRole", role);
                    } else if ("USER".equals(type)) {
                        authorities.add(new SimpleGrantedAuthority("ROLE_USER"));
                        
                        request.setAttribute("userId", jwtUtil.extractUserId(token));
                    }
                    
                    UsernamePasswordAuthenticationToken authentication = 
                        new UsernamePasswordAuthenticationToken(email, null, authorities);
                    
                    SecurityContextHolder.getContext().setAuthentication(authentication);
                    
                    request.setAttribute("userEmail", email);
                    request.setAttribute("userType", type);
                }
            } catch (Exception e) {
                logger.error("Erreur lors de la validation du token JWT: " + e.getMessage());
            }
        }
        
        filterChain.doFilter(request, response);
    }
}
