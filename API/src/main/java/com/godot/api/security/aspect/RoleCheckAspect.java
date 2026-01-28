package com.godot.api.security.aspect;

import com.godot.api.model.AdminRole;
import com.godot.api.security.annotation.RequireAdmin;
import com.godot.api.security.annotation.RequireAuth;
import com.godot.api.security.annotation.RequireRole;
import jakarta.servlet.http.HttpServletRequest;
import org.aspectj.lang.JoinPoint;
import org.aspectj.lang.annotation.Aspect;
import org.aspectj.lang.annotation.Before;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Component;
import org.springframework.web.context.request.RequestContextHolder;
import org.springframework.web.context.request.ServletRequestAttributes;
import org.springframework.web.server.ResponseStatusException;

@Aspect
@Component
public class RoleCheckAspect {

    private static final String USER_TYPE_ATTR = "userType";
    private static final String ADMIN_TYPE = "ADMIN";

    private final HttpServletRequest request;

    public RoleCheckAspect(HttpServletRequest request) {
        this.request = request;
    }

    @Before("@annotation(requireAuth)")
    public void checkAuthentication(JoinPoint joinPoint, RequireAuth requireAuth) {
        String userType = (String) request.getAttribute(USER_TYPE_ATTR);
        
        if (userType == null) {
            throw new ResponseStatusException(
                HttpStatus.UNAUTHORIZED, 
                "Authentification requise"
            );
        }
    }

    @Before("@annotation(requireAdmin)")
    public void checkAdminAuthentication(JoinPoint joinPoint, RequireAdmin requireAdmin) {
        String userType = (String) request.getAttribute(USER_TYPE_ATTR);
        
        if (!ADMIN_TYPE.equals(userType)) {
            throw new ResponseStatusException(
                HttpStatus.FORBIDDEN, 
                "Accès réservé aux administrateurs"
            );
        }
    }

    @Before("@annotation(requireRole)")
    public void checkRole(JoinPoint joinPoint, RequireRole requireRole) {
        String userType = (String) request.getAttribute(USER_TYPE_ATTR);
        
        if (!ADMIN_TYPE.equals(userType)) {
            throw new ResponseStatusException(
                HttpStatus.FORBIDDEN, 
                "Accès réservé aux administrateurs"
            );
        }
        
        AdminRole userRole = (AdminRole) request.getAttribute("adminRole");
        AdminRole requiredRole = requireRole.value();
        
        if (userRole == null) {
            throw new ResponseStatusException(
                HttpStatus.FORBIDDEN, 
                "Rôle administrateur non trouvé"
            );
        }
        
        if (userRole == AdminRole.SUPER_ADMIN) {
            return;
        }
        
        if (userRole != requiredRole) {
            throw new ResponseStatusException(
                HttpStatus.FORBIDDEN, 
                "Rôle insuffisant. Requis: " + requiredRole + ", Actuel: " + userRole
            );
        }
    }
}
