const express = require('express');
const router = express.Router();
const { getAllPlayers, getPlayerById, createPlayer, updatePlayer, deletePlayer } = require('../services/apiService');

function mapToFrontendPlayer(raw) {
    if (!raw) return null;

    // Support different naming conventions from external API or mocks
    const playerId = raw.playerId || raw.player_id || raw.id || raw.playerId;
    const userId = raw.userId || raw.user_id || raw.userId;
    const username = raw.username || raw.p_username || raw.userName || raw.pUsername;
    const userTag = raw.userTag || raw.p_usertag || raw.usertag || raw.pUsertag;
    const creationDate = raw.creationDate || raw.p_creationdate || raw.creation_date || raw.p_creationdate;
    const lastConnection = raw.lastConnection || raw.p_lastconnection || raw.last_connection || raw.p_lastconnection;
    const inGame = typeof raw.inGame === 'boolean' ? raw.inGame : (typeof raw.p_ingame === 'boolean' ? raw.p_ingame : (raw.p_ingame === 'True' || raw.p_ingame === 'true' || raw.inGame === 'True' || raw.inGame === 'true'));

    return {
        player_id: playerId,
        user_id: userId,
        p_username: username,
        p_usertag: userTag,
        p_creationdate: creationDate,
        p_lastconnection: lastConnection,
        p_ingame: !!inGame,
        // keep original for reference
        _raw: raw
    };
}

// GET /api/players/utilisateurs/:userid - Récupérer un joueur par userId (AVANT /:id)
router.get('/utilisateurs/:userid', async (req, res) => {
    try {
        console.log('🔍 Recherche joueur par userId:', req.params.userid);
        const response = await getAllPlayers();
        const players = Array.isArray(response) ? response : (response.data && Array.isArray(response.data)) ? response.data : [];
        console.log('📋 Nombre de joueurs récupérés:', players.length);
        
        // Log des premiers joueurs pour voir la structure
        if (players.length > 0) {
            console.log('📄 Exemple de joueur:', JSON.stringify(players[0], null, 2));
        }
        
        const found = players.find(p => {
            const hasMatch = (p.user_id && p.user_id === req.params.userid) || 
                           (p.userId && p.userId === req.params.userid);
            if (hasMatch) {
                console.log('✅ Joueur trouvé:', p);
            }
            return hasMatch;
        });
        
        if (!found) {
            console.log('❌ Aucun joueur trouvé avec userId:', req.params.userid);
            return res.status(404).json({ error: 'Joueur non trouvé pour cet userId' });
        }
        console.log('✅ Retour du joueur mappé');
        res.json(mapToFrontendPlayer(found));
    } catch (error) {
        console.error('Erreur:', error);
        res.status(500).json({ error: error.message });
    }
});

// GET /api/players/username/:username - Récupérer un joueur par username (AVANT /:id)
router.get('/username/:username', async (req, res) => {
    try {
        const response = await getAllPlayers();
        console.log('📋 Response de getAllPlayers:', typeof response, Array.isArray(response), response?.constructor?.name);
        if (response && response.data) console.log('Response.data:', typeof response.data, Array.isArray(response.data));
        
        // Gérer les différentes structures possibles
        const players = Array.isArray(response) ? response : (response.data && Array.isArray(response.data)) ? response.data : [];
        console.log('✅ Players array:', players.length, 'items');
        
        const found = players.find(p => p.p_username === req.params.username || p.username === req.params.username || p.userTag === req.params.username || p.usertag === req.params.username);
        if (!found) {
            return res.status(404).json({ error: 'Joueur non trouvé' });
        }
        res.json(mapToFrontendPlayer(found));
    } catch (error) {
        console.error('❌ Erreur:', error);
        res.status(500).json({ error: error.message });
    }
});

// GET /api/players/usertag/:usertag - Récupérer un joueur par usertag (AVANT /:id)
router.get('/usertag/:usertag', async (req, res) => {
    try {
        const response = await getAllPlayers();
        // Gérer les différentes structures possibles
        const players = Array.isArray(response) ? response : (response.data && Array.isArray(response.data)) ? response.data : [];
        const found = players.find(p => p.p_usertag === req.params.usertag || p.userTag === req.params.usertag || p.usertag === req.params.usertag || p.username === req.params.usertag);
        if (!found) {
            return res.status(404).json({ error: 'Joueur non trouvé' });
        }
        res.json(mapToFrontendPlayer(found));
    } catch (error) {
        console.error('Erreur:', error);
        res.status(500).json({ error: error.message });
    }
});

// GET /api/players - Récupérer tous les joueurs
router.get('/', async (req, res) => {
    try {
        const players = await getAllPlayers();
        // Normalize list
        const list = (Array.isArray(players) ? players : (players && players.data && Array.isArray(players.data) ? players.data : [])).map(mapToFrontendPlayer);
        res.json(list);
    } catch (error) {
        console.error('Erreur:', error);
        res.status(500).json({ error: error.message });
    }
});

// GET /api/players/:id - Récupérer un joueur par ID (APRÈS les routes spécifiques)
router.get('/:id', async (req, res) => {
    try {
        const player = await getPlayerById(req.params.id);
        res.json(mapToFrontendPlayer(player));
    } catch (error) {
        console.error('Erreur:', error);
        res.status(error.response?.status || 500).json({ error: error.message });
    }
});

// POST /api/players - Créer un joueur
router.post('/', async (req, res) => {
    try {
        const newPlayer = await createPlayer(req.body);
        res.status(201).json(newPlayer);
    } catch (error) {
        console.error('Erreur:', error);
        res.status(error.response?.status || 500).json({ error: error.message });
    }
});

// PUT /api/players/:id - Mettre à jour un joueur
router.put('/:id', async (req, res) => {
    try {
        const updatedPlayer = await updatePlayer(req.params.id, req.body);
        res.json(updatedPlayer);
    } catch (error) {
        console.error('Erreur:', error);
        res.status(error.response?.status || 500).json({ error: error.message });
    }
});

// DELETE /api/players/:id - Supprimer un joueur
router.delete('/:id', async (req, res) => {
    try {
        await deletePlayer(req.params.id);
        res.json({ message: 'Joueur supprimé avec succès' });
    } catch (error) {
        console.error('Erreur:', error);
        res.status(error.response?.status || 500).json({ error: error.message });
    }
});

module.exports = router;
