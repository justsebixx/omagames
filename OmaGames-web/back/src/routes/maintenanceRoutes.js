const express = require('express');
const router = express.Router();
const {
    getSystemStatus,
    getComponentsHealth,
    getRequestMetrics,
    getPerformanceMetrics
} = require('../controllers/maintenanceController');
const { authenticateToken, requireAdmin } = require('../middlewares/authMiddleware');

/**
 * Routes pour la maintenance et le monitoring du système
 * Toutes les routes nécessitent une authentification admin
 */

// GET /api/maintenance/status - État complet du système
router.get('/status', authenticateToken, requireAdmin, getSystemStatus);

// GET /api/maintenance/components - État des composants
router.get('/components', authenticateToken, requireAdmin, getComponentsHealth);

// GET /api/maintenance/metrics/requests - Métriques des requêtes
router.get('/metrics/requests', authenticateToken, requireAdmin, getRequestMetrics);

// GET /api/maintenance/metrics/performance - Métriques de performance
router.get('/metrics/performance', authenticateToken, requireAdmin, getPerformanceMetrics);

module.exports = router;
