package com.godot.api.service;

import com.godot.api.exception.DuplicateResourceException;
import com.godot.api.exception.ResourceNotFoundException;
import com.godot.api.model.Utilisateur;
import com.godot.api.model.UserAddress;
import com.godot.api.repository.UtilisateurRepository;
import com.godot.api.repository.UserAddressRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.UUID;

@Service
@RequiredArgsConstructor
public class UtilisateurService {

    private final UtilisateurRepository utilisateurRepository;
    private final UserAddressRepository userAddressRepository;

    @Transactional
    public Utilisateur createUtilisateur(Utilisateur utilisateur) {
        if (utilisateurRepository.existsByEmail(utilisateur.getEmail())) {
            throw new DuplicateResourceException("Email déjà utilisé");
        }
        if (utilisateur.getPhone() != null && utilisateurRepository.existsByPhone(utilisateur.getPhone())) {
            throw new DuplicateResourceException("Numéro de téléphone déjà utilisé");
        }
        return utilisateurRepository.save(utilisateur);
    }

    public List<Utilisateur> getAllUtilisateurs() {
        return utilisateurRepository.findAll();
    }

    public Utilisateur getUtilisateurById(UUID userId) {
        return utilisateurRepository.findById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("Utilisateur non trouvé avec l'ID: " + userId));
    }

    public Utilisateur getUtilisateurByEmail(String email) {
        return utilisateurRepository.findByEmail(email)
                .orElseThrow(() -> new ResourceNotFoundException("Utilisateur non trouvé avec l'email: " + email));
    }

    @Transactional
    public Utilisateur updateUtilisateur(UUID userId, Utilisateur utilisateur) {
        Utilisateur existingUtilisateur = getUtilisateurById(userId);

        if (utilisateur.getFirstName() != null) {
            existingUtilisateur.setFirstName(utilisateur.getFirstName());
        }
        if (utilisateur.getLastName() != null) {
            existingUtilisateur.setLastName(utilisateur.getLastName());
        }
        if (utilisateur.getEmail() != null && !utilisateur.getEmail().equals(existingUtilisateur.getEmail())) {
            if (utilisateurRepository.existsByEmail(utilisateur.getEmail())) {
                throw new DuplicateResourceException("Email déjà utilisé");
            }
            existingUtilisateur.setEmail(utilisateur.getEmail());
        }
        if (utilisateur.getPhone() != null && !utilisateur.getPhone().equals(existingUtilisateur.getPhone())) {
            if (utilisateurRepository.existsByPhone(utilisateur.getPhone())) {
                throw new DuplicateResourceException("Numéro de téléphone déjà utilisé");
            }
            existingUtilisateur.setPhone(utilisateur.getPhone());
        }
        if (utilisateur.getLocation() != null) {
            existingUtilisateur.setLocation(utilisateur.getLocation());
        }
        if (utilisateur.getAvatar() != null) {
            existingUtilisateur.setAvatar(utilisateur.getAvatar());
        }
        if (utilisateur.getBirthDate() != null) {
            existingUtilisateur.setBirthDate(utilisateur.getBirthDate());
        }

        return utilisateurRepository.save(existingUtilisateur);
    }

    @Transactional
    public void deleteUtilisateur(UUID userId) {
        if (!utilisateurRepository.existsById(userId)) {
            throw new ResourceNotFoundException("Utilisateur non trouvé avec l'ID: " + userId);
        }
        utilisateurRepository.deleteById(userId);
    }

    @Transactional
    public Utilisateur verifyUtilisateur(UUID userId) {
        Utilisateur utilisateur = getUtilisateurById(userId);
        utilisateur.setIsVerified(true);
        utilisateur.setVerificationMailSent(true);
        return utilisateurRepository.save(utilisateur);
    }

    @Transactional
    public UserAddress createOrUpdateAddress(UUID userId, UserAddress address) {
        address.setUserId(userId);
        return userAddressRepository.findByUserId(userId)
                .map(existing -> {
                    existing.setPath(address.getPath());
                    existing.setZipCode(address.getZipCode());
                    existing.setCity(address.getCity());
                    existing.setCountry(address.getCountry());
                    return userAddressRepository.save(existing);
                })
                .orElseGet(() -> userAddressRepository.save(address));
    }

    public UserAddress getAddressByUserId(UUID userId) {
        return userAddressRepository.findByUserId(userId)
                .orElse(null);
    }

    @Transactional
    public void updateAvatar(UUID userId, byte[] bytes, String contentType) {
        Utilisateur utilisateur = getUtilisateurById(userId);
        utilisateur.setAvatar(bytes);
        utilisateur.setAvatarContentType(contentType);
        utilisateurRepository.save(utilisateur);
    }
}
