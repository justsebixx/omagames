const express = require('express');
const router = express.Router();
const { getAllPlayers, getPlayerById, createPlayer, updatePlayer, deletePlayer } = require('../services/apiService');

function mapToFrontendPlayer(raw) {
    if (!raw) return null;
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
        _raw: raw
    };
}

router.get('/user/:userid', async (req, res) => {
    try {
        console.log('Recherche joueur par userId:', req.params.userid);
        const response = await getAllPlayers();
        const players = Array.isArray(response) ? response : (response.data && Array.isArray(response.data)) ? response.data : [];
        console.log('Nombre de joueurs récupérés:', players.length);
        
        if (players.length > 0) {
            console.log('Exemple de joueur:', JSON.stringify(players[0], null, 2));
        }
        
        const found = players.find(p => {
            const hasMatch = (p.user_id && p.user_id === req.params.userid) || 
                           (p.userId && p.userId === req.params.userid);
            if (hasMatch) {
                console.log('Joueur trouvé:', p);
            }
            return hasMatch;
        });
        
        if (!found) {
            console.log('Aucun joueur trouvé avec userId:', req.params.userid);
            return res.status(404).json({ error: 'Joueur non trouvé pour cet userId' });
        }
        console.log('Retour du joueur mappé');
        res.json(mapToFrontendPlayer(found));
    } catch (error) {
        console.error('Erreur:', error);
        res.status(500).json({ error: error.message });
    }
});

router.get('/username/:username', async (req, res) => {
    try {
        const response = await getAllPlayers();
        console.log('Response de getAllPlayers:', typeof response, Array.isArray(response), response?.constructor?.name);
        if (response && response.data) console.log('Response.data:', typeof response.data, Array.isArray(response.data));
        
        const players = Array.isArray(response) ? response : (response.data && Array.isArray(response.data)) ? response.data : [];
        console.log('Players array:', players.length, 'items');
        
        const found = players.find(p => p.p_username === req.params.username || p.username === req.params.username || p.userTag === req.params.username || p.usertag === req.params.username);
        if (!found) {
            return res.status(404).json({ error: 'Joueur non trouvé' });
        }
        res.json(mapToFrontendPlayer(found));
    } catch (error) {
        console.error('Erreur:', error);
        res.status(500).json({ error: error.message });
    }
});

router.get('/usertag/:usertag', async (req, res) => {
    try {
        const response = await getAllPlayers();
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

router.get('/', async (req, res) => {
    try {
        const players = await getAllPlayers();
        const list = (Array.isArray(players) ? players : (players && players.data && Array.isArray(players.data) ? players.data : [])).map(mapToFrontendPlayer);
        res.json(list);
    } catch (error) {
        console.error('Erreur:', error);
        res.status(500).json({ error: error.message });
    }
});

router.get('/:id', async (req, res) => {
    try {
        const player = await getPlayerById(req.params.id);
        res.json(mapToFrontendPlayer(player));
    } catch (error) {
        console.error('Erreur:', error);
        res.status(error.response?.status || 500).json({ error: error.message });
    }
});

router.post('/', async (req, res) => {
    try {
        const newPlayer = await createPlayer(req.body);
        res.status(201).json(newPlayer);
    } catch (error) {
        console.error('Erreur:', error);
        res.status(error.response?.status || 500).json({ error: error.message });
    }
});

router.put('/:id', async (req, res) => {
    try {
        const updatedPlayer = await updatePlayer(req.params.id, req.body);
        res.json(updatedPlayer);
    } catch (error) {
        console.error('Erreur:', error);
        res.status(error.response?.status || 500).json({ error: error.message });
    }
});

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
