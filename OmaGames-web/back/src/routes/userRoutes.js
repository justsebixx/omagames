const express = require('express');
const router = express.Router();
const userController = require('../controllers/userController');
const { authenticateToken } = require('../middlewares/authMiddleware');

// Routes protégées (nécessitent une authentification JWT)

// Récupérer le profil de l'utilisateur connecté
router.get('/profile', authenticateToken, userController.getProfile);

// Mettre à jour le profil de l'utilisateur connecté
router.put('/profile', authenticateToken, userController.updateProfile);

// Statistiques des utilisateurs (DOIT être avant /:id)
router.get('/stats', authenticateToken, userController.getUserStats);

// Récupérer tous les utilisateurs (avec pagination et recherche)
router.get('/', authenticateToken, userController.getAllUsers);

// Récupérer un utilisateur par ID
router.get('/:id', authenticateToken, userController.getUserById);

// Mettre à jour un utilisateur par ID (pour admin)
router.put('/:id', authenticateToken, userController.updateUser);

// Supprimer un utilisateur
router.delete('/:id', authenticateToken, userController.deleteUser);

module.exports = router;
