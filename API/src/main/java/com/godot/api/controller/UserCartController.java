package com.godot.api.controller;

import com.godot.api.dto.ApiResponse;
import com.godot.api.model.UserCart;
import com.godot.api.service.UserCartService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * Contrôleur REST pour la gestion du panier des utilisateurs
 */
@RestController
@RequestMapping("/api/cart")
@RequiredArgsConstructor
public class UserCartController {

    private final UserCartService userCartService;

    @PostMapping
    public ResponseEntity<ApiResponse<UserCart>> addItemToCart(
            @RequestParam String userId,
            @RequestParam Integer itemId,
            @RequestParam(required = false) Integer quantity) {
        try {
            UserCart cart = userCartService.addItemToCart(userId, itemId, quantity);
            return ResponseEntity.status(HttpStatus.CREATED)
                    .body(ApiResponse.success("Item ajouté au panier", cart));
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.BAD_REQUEST)
                    .body(ApiResponse.error(e.getMessage()));
        }
    }

    @GetMapping("/user/{userId}")
    public ResponseEntity<ApiResponse<List<UserCart>>> getCartByUserId(@PathVariable String userId) {
        List<UserCart> cart = userCartService.getCartByUserId(userId);
        return ResponseEntity.ok(ApiResponse.success(cart));
    }

    @GetMapping("/user/{userId}/total")
    public ResponseEntity<ApiResponse<Integer>> getTotalItems(@PathVariable String userId) {
        Integer total = userCartService.getTotalItems(userId);
        return ResponseEntity.ok(ApiResponse.success(total));
    }

    @PutMapping("/user/{userId}/item/{itemId}")
    public ResponseEntity<ApiResponse<UserCart>> updateQuantity(
            @PathVariable String userId,
            @PathVariable Integer itemId,
            @RequestParam Integer quantity) {
        try {
            UserCart updated = userCartService.updateQuantity(userId, itemId, quantity);
            if (updated == null) {
                return ResponseEntity.ok(ApiResponse.success("Item retiré du panier (quantité = 0)", null));
            }
            return ResponseEntity.ok(ApiResponse.success("Quantité mise à jour", updated));
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body(ApiResponse.error(e.getMessage()));
        }
    }

    @DeleteMapping("/user/{userId}/item/{itemId}")
    public ResponseEntity<ApiResponse<Void>> removeItemFromCart(
            @PathVariable String userId,
            @PathVariable Integer itemId) {
        try {
            userCartService.removeItemFromCart(userId, itemId);
            return ResponseEntity.ok(ApiResponse.success("Item retiré du panier", null));
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.NOT_FOUND)
                    .body(ApiResponse.error(e.getMessage()));
        }
    }

    @DeleteMapping("/user/{userId}/clear")
    public ResponseEntity<ApiResponse<Void>> clearCart(@PathVariable String userId) {
        try {
            userCartService.clearCart(userId);
            return ResponseEntity.ok(ApiResponse.success("Panier vidé", null));
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.BAD_REQUEST)
                    .body(ApiResponse.error(e.getMessage()));
        }
    }
}
