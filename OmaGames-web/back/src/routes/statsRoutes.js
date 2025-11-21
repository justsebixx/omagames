const express = require('express');
const router = express.Router();
const { getAllPlayerGameStats, getPlayerGameStatById } = require('../services/apiService');
const { apiClient } = require('../services/apiService');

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
        const stats = await apiClient.get(`/player-game-stats?player_id=${req.params.playerId}`);
        res.json(stats.data);
    } catch (error) {
        console.error('Erreur:', error);
        res.status(error.response?.status || 500).json({ error: error.message });
    }
});

module.exports = router;
