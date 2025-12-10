package com.godot.api.service;

import com.godot.api.exception.ResourceNotFoundException;
import com.godot.api.model.Item;
import com.godot.api.repository.ItemRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
@RequiredArgsConstructor
public class ItemService {

    private final ItemRepository itemRepository;

    @Transactional
    public Item createItem(Item item) {
        return itemRepository.save(item);
    }

    public List<Item> getAllItems() {
        return itemRepository.findAll();
    }

    public List<Item> getActiveItems() {
        return itemRepository.findByIsActiveTrue();
    }

    public Item getItemById(Integer idItem) {
        return itemRepository.findById(idItem)
                .orElseThrow(() -> new ResourceNotFoundException("Item non trouvé avec l'ID: " + idItem));
    }

    public List<Item> getItemsByGame(String idGame) {
        return itemRepository.findByIdGame(idGame);
    }

    public List<Item> getActiveItemsByGame(String idGame) {
        return itemRepository.findByIdGameAndIsActiveTrue(idGame);
    }

    public List<Item> getItemsByMaxPrice(Double maxPrice) {
        return itemRepository.findByPriceLessThanEqual(maxPrice);
    }

    public List<Item> searchItemsByName(String name) {
        return itemRepository.findByNameContainingIgnoreCase(name);
    }

    @Transactional
    public Item updateItem(Integer idItem, Item item) {
        Item existingItem = getItemById(idItem);
        
        if (item.getName() != null) {
            existingItem.setName(item.getName());
        }
        if (item.getDescription() != null) {
            existingItem.setDescription(item.getDescription());
        }
        if (item.getIdGame() != null) {
            existingItem.setIdGame(item.getIdGame());
        }
        if (item.getPicture() != null) {
            existingItem.setPicture(item.getPicture());
        }
        if (item.getPrice() != null) {
            existingItem.setPrice(item.getPrice());
        }
        if (item.getIsActive() != null) {
            existingItem.setIsActive(item.getIsActive());
        }
        
        return itemRepository.save(existingItem);
    }

    @Transactional
    public Item setItemActive(Integer idItem, Boolean isActive) {
        Item item = getItemById(idItem);
        item.setIsActive(isActive);
        return itemRepository.save(item);
    }

    @Transactional
    public void deleteItem(Integer idItem) {
        if (!itemRepository.existsById(idItem)) {
            throw new ResourceNotFoundException("Item non trouvé avec l'ID: " + idItem);
        }
        itemRepository.deleteById(idItem);
    }
}
