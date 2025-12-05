const express = require('express');
const router = express.Router();
const { getAllPlayerGameStats, getPlayerGameStatById } = require('../services/apiService');
const { apiClient } = require('../services/apiService');
const {
    getDashboardStats,
    getConnectedNow,
    getConnectionStats,
    getRegistrationStats
} = require('../controllers/statsController');

// GET /api/stats - Récupérer toutes les stats
router.get('/', async (req, res) => {
    try {
        const stats = await getAllPlayerGameStats();
        res.json(stats);
    } catch (error) {
        console.error('Erreur:', error);
        res.status(500).json({ error: error.message });
    }
});

// GET /api/stats/:id - Récupérer une stat par ID
router.get('/:id', async (req, res) => {
    try {
        const stat = await getPlayerGameStatById(req.params.id);
        res.json(stat);
    } catch (error) {
        console.error('Erreur:', error);
        res.status(error.response?.status || 500).json({ error: error.message });
    }
});

// GET /api/stats/player/:playerId - Récupérer les stats d'un joueur
router.get('/player/:playerId', async (req, res) => {
    try {
        console.log('📊 Requête stats pour playerId:', req.params.playerId);
        const stats = await apiClient.get(`/stats/player/${req.params.playerId}`);
        console.log('✅ Stats récupérées:', stats.data);
        res.json(stats.data);
    } catch (error) {
        console.error('❌ Erreur stats:', error.message);
        res.status(error.response?.status || 500).json({
            error: error.message,
            details: error.response?.data
        });
    }
});

// GET /api/stats/game/:gameId - Récupérer les stats par jeu (pour leaderboard)
router.get('/game/:gameId', async (req, res) => {
    try {
        console.log('🎮 Requête leaderboard pour gameId:', req.params.gameId);
        const stats = await apiClient.get(`/stats/game/${req.params.gameId}`);
        console.log('✅ Leaderboard récupéré:', stats.data);
        res.json(stats.data);
    } catch (error) {
        console.error('❌ Erreur leaderboard:', error.message);
        res.status(error.response?.status || 500).json({
            error: error.message,
            details: error.response?.data
        });
    }
});

// GET /api/dashboard/leaderboard/:gameId - Nouvelle route pour le classement optimisé
router.get('/dashboard/leaderboard/:gameId', async (req, res) => {
    try {
        console.log('🏆 Requête dashboard leaderboard pour gameId:', req.params.gameId);

        // Transmettre le paramètre size à l'API externe si fourni
        const queryParams = req.query.size ? `?size=${req.query.size}` : '';
        const leaderboard = await apiClient.get(`/dashboard/leaderboard/${req.params.gameId}${queryParams}`);

        console.log('✅ Dashboard leaderboard récupéré:', leaderboard.data);
        res.json(leaderboard.data);
    } catch (error) {
        console.error('❌ Erreur dashboard leaderboard:', error.message);
        res.status(error.response?.status || 500).json({
            error: error.message,
            details: error.response?.data
        });
    }
});

// ==================== ROUTES STATISTIQUES DASHBOARD (MOCKÉES) ====================

/**
 * GET /api/stats/dashboard
 * Récupère toutes les statistiques du dashboard en une seule requête
 */
router.get('/dashboard', getDashboardStats);

/**
 * GET /api/stats/connected-now
 * Récupère le nombre de joueurs connectés actuellement
 */
router.get('/connected-now', getConnectedNow);

/**
 * GET /api/stats/connections?period=24h|week|30days
 * Récupère les stats de connexion par période
 */
router.get('/connections', getConnectionStats);

/**
 * GET /api/stats/registrations?period=today|week|30days
 * Récupère les stats d'inscriptions par période
 */
router.get('/registrations', getRegistrationStats);

module.exports = router;
