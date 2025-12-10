const express = require('express');
const router = express.Router();
const {
    getSystemStatus,
    getComponentsHealth,
    getRequestMetrics,
    getPerformanceMetrics
} = require('../controllers/maintenanceController');
const { authenticateToken, requireAdmin } = require('../middlewares/authMiddleware');

// --- Monitoring & Maintenance ---

// État global du système
router.get('/status', authenticateToken, requireAdmin, getSystemStatus);

// Santé des composants
router.get('/components', authenticateToken, requireAdmin, getComponentsHealth);

// Statistiques des requêtes
router.get('/metrics/requests', authenticateToken, requireAdmin, getRequestMetrics);

// Performances
router.get('/metrics/performance', authenticateToken, requireAdmin, getPerformanceMetrics);

module.exports = router;