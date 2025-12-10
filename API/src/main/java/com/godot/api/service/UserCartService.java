package com.godot.api.service;

import com.godot.api.exception.ResourceNotFoundException;
import com.godot.api.model.UserCart;
import com.godot.api.model.UserCartId;
import com.godot.api.repository.UserCartRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
@RequiredArgsConstructor
public class UserCartService {

    private final UserCartRepository userCartRepository;

    @Transactional
    public UserCart addItemToCart(String userId, Integer itemId, Integer quantity) {
        UserCartId id = new UserCartId(userId, itemId);
        
        return userCartRepository.findById(id)
                .map(existing -> {
                    existing.setQuantity(existing.getQuantity() + (quantity != null ? quantity : 1));
                    return userCartRepository.save(existing);
                })
                .orElseGet(() -> {
                    UserCart cart = new UserCart();
                    cart.setUserId(userId);
                    cart.setItemId(itemId);
                    cart.setQuantity(quantity != null ? quantity : 1);
                    return userCartRepository.save(cart);
                });
    }

    public List<UserCart> getCartByUserId(String userId) {
        return userCartRepository.findByUserId(userId);
    }

    public Integer getTotalItems(String userId) {
        Integer total = userCartRepository.getTotalItemsInCart(userId);
        return total != null ? total : 0;
    }

    @Transactional
    public UserCart updateQuantity(String userId, Integer itemId, Integer quantity) {
        UserCartId id = new UserCartId(userId, itemId);
        UserCart cart = userCartRepository.findById(id)
                .orElseThrow(() -> new ResourceNotFoundException("Item non trouvé dans le panier"));
        
        if (quantity <= 0) {
            userCartRepository.deleteById(id);
            return null;
        }
        
        cart.setQuantity(quantity);
        return userCartRepository.save(cart);
    }

    @Transactional
    public void removeItemFromCart(String userId, Integer itemId) {
        UserCartId id = new UserCartId(userId, itemId);
        if (!userCartRepository.existsById(id)) {
            throw new ResourceNotFoundException("Item non trouvé dans le panier");
        }
        userCartRepository.deleteById(id);
    }

    @Transactional
    public void clearCart(String userId) {
        userCartRepository.deleteByUserId(userId);
    }
}
