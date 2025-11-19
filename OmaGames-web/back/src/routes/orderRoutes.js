const express = require('express');
const router = express.Router();
const orderController = require('../controllers/orderController');
const { authenticateToken } = require('../middlewares/authMiddleware');

// Toutes les routes nécessitent une authentification

// Routes spécifiques DOIVENT être avant /:id
// Récupérer les commandes de l'utilisateur connecté
router.get('/my-orders', authenticateToken, orderController.getMyOrders);

// Statistiques des commandes
router.get('/stats', authenticateToken, orderController.getOrderStats);

// Récupérer toutes les commandes (admin)
router.get('/', authenticateToken, orderController.getAllOrders);

// Créer une nouvelle commande
router.post('/', authenticateToken, orderController.createOrder);

// Récupérer une commande par ID
router.get('/:id', authenticateToken, orderController.getOrderById);

// Mettre à jour le statut d'une commande (admin)
router.patch('/:id/status', authenticateToken, orderController.updateOrderStatus);

module.exports = router;
