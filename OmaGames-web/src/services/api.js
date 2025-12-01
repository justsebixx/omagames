import axios from 'axios';

// Configuration de base pour les appels API
const API_BASE_URL = import.meta.env.VITE_API_URL;

const api = axios.create({
    baseURL: API_BASE_URL,
    timeout: 10000,
    headers: {
        'Content-Type': 'application/json'
    }
});

// Intercepteur Token
api.interceptors.request.use(
    (config) => {
        const token = localStorage.getItem('token');
        if (token) config.headers.Authorization = `Bearer ${token}`;
        return config;
    },
    (error) => Promise.reject(error)
);

// Intercepteur Erreurs
api.interceptors.response.use(
    (response) => response,
    (error) => {
        if (error.response?.status === 401) {
            localStorage.removeItem('token');
        }
        return Promise.reject(error);
    }
);

// ================ EXEMPLES D'APPELS API ================

// Récupérer tous les utilisateurs
export const getAllUsers = async (page = 1, limit = 10) => {
    try {
        const response = await api.get(`/utilisateurs`);
        console.log('Réponse API utilisateurs:', response);
        return response.data;
    } catch (error) {
        console.error('Erreur lors de la récupération des utilisateurs:', error);
        throw error;
    }
};


// ================ NORMALISATION DES DONNÉES JAVA ================

function normalizePlayer(p) {
    if (!p) return null;
    const item = Array.isArray(p) ? p[0] : p;
    
    // Sécurité si l'objet est vide
    if (!item || (!item.player_id && !item.playerId && !item.id)) return null;

    return {
        player_id: item.player_id || item.playerId || item.id,
        p_username: item.p_username || item.username || item.login || item.name,
        p_usertag: item.p_usertag || item.userTag || item.usertag,
        p_creationdate: item.p_creationdate || item.creationDate,
        p_lastconnection: item.p_lastconnection || item.lastConnection,
        p_ingame: typeof item.p_ingame !== 'undefined' ? item.p_ingame : (item.inGame || false)
    };
}

const normalizeStat = (s) => {
    if (!s) return null;
    
    const gamePlayed = Number(s.gamePlayed ?? s.gameplayed ?? s.pgs_gameplayed ?? s.gamesPlayed ?? 0) || 0;
    const wins = Number(s.wins ?? s.pgs_win ?? 0) || 0;
    const losses = Number(s.losses ?? s.pgs_lose ?? s.lose ?? 0) || 0;
    
    // --- GESTION DES IDs (Basée sur vos classes Java) ---
    // Java: private UUID playerId; -> JSON: "playerId"
    // Java: private String gameId; -> JSON: "gameId"
    
    let gameId = s.gameId ?? s.pgs_game_id ?? s.game_id ?? '';
    let pgsPlayerId = s.playerId ?? s.player_id ?? s.pgs_player_id ?? s.userId;

    // Fallback au cas où un jour vous passez en @EmbeddedId (clé composite imbriquée)
    if (s.id && typeof s.id === 'object') {
        if (!pgsPlayerId) pgsPlayerId = s.id.playerId || s.id.player_id;
        if (!gameId) gameId = s.id.gameId || s.id.game_id;
    }
    
    // Fallback objet player imbriqué
    if (!pgsPlayerId && s.player) {
        pgsPlayerId = s.player.id || s.player.playerId;
    }

    // Gestion du temps
    let timePlayedSec = 0;
    if (typeof s.timePlayed === 'number') timePlayedSec = s.timePlayed;
    else if (typeof s.pgs_timeplayed === 'number') timePlayedSec = s.pgs_timeplayed;
    else if (typeof s.pgs_timeplayed_seconds === 'number') timePlayedSec = s.pgs_timeplayed_seconds;
    
    return {
        ...s,
        // On standardise tout ici pour le Frontend
        pgs_player_id: pgsPlayerId,
        pgs_gameplayed: gamePlayed,
        pgs_win: wins,
        pgs_lose: losses,
        pgs_game_id: gameId,
        pgs_timeplayed_seconds: timePlayedSec,
        raw: s
    };
};

// Récupérer un utilisateur par son userId
export const getUserbyPlayer = async (userId) => {
    try {
        const response = await api.get(`/players/utilisateurs/${userId}`);
        console.log('Réponse API utilisateur par ID:', response);
        return response.data;
    } catch (error) {
        console.error('Erreur lors de la récupération de l\'utilisateur:', error);
        throw error;
    }
};

// Modifier un utilisateur
export const updateUser = async (userId, userData) => {
    try {
        const response = await api.put(`/utilisateurs/${userId}`, userData);
        return response.data;
    } catch (error) {
        console.error('Erreur lors de la modification de l\'utilisateur:', error);
        throw error;
    }
};

// Supprimer un utilisateur
export const deleteUser = async (userId) => {
    try {
        const response = await api.delete(`/users/${userId}`);
        return response.data;
    } catch (error) {
        console.error('Erreur lors de la suppression de l\'utilisateur:', error);
        throw error;
    }
};

// --- Auth ---
export const login = async (email, password) => {
    const response = await api.post('/auth/login', { email, password });
    if (response.data.token) {
        localStorage.setItem('token', response.data.token);
        localStorage.setItem('user', JSON.stringify(response.data.user));
    }
    return response.data;
};
export const register = async (userData) => {
    const response = await api.post('/auth/register', userData);
    return response.data;
};
export const logout = () => {
    localStorage.removeItem('token');
    localStorage.removeItem('user');
    window.location.href = '/login';
};
export const checkHealth = async () => {
    const response = await api.get('/health');
    return response.data;
};

// --- Joueurs ---
export const getPlayerByUsername = async (username) => {
    const response = await api.get(`/players/username/${encodeURIComponent(username)}`);
    return normalizePlayer(response.data.data || response.data);
};
export const getPlayerById = async (playerId) => {
    const response = await api.get(`/players/${encodeURIComponent(playerId)}`);
    return normalizePlayer(response.data.data || response.data);
};
export const getPlayerByUsertag = async (usertag) => {
    const response = await api.get(`/players/usertag/${encodeURIComponent(usertag)}`);
    return normalizePlayer(response.data.data || response.data);
};
export const updatePlayer = async (id, data) => {
    return api.put(`/players/${id}`, data);
};
export const deletePlayer = async (id) => {
    return api.delete(`/players/${id}`);
};

// ================ STATS & CLASSEMENT (CORRIGÉ) ================

// Récupère les stats personnelles d'un joueur
export const getPlayerGameStats = async (playerId) => {
    try {
        // Utilisation de la route qui passe par le backend Node.js
        const response = await api.get(`/stats/player/${playerId}`);
        console.log('Réponse brute stats:', response);
        const payload = response.data && response.data.data ? response.data.data : response.data;
        const list = Array.isArray(payload) ? payload : (payload ? [payload] : []);
        const normalized = list.map(normalizeStat).filter(s => s !== null);
        console.log('Stats normalisées:', normalized);
        return normalized;
    } catch (error) {
        console.error('Erreur lors de la récupération des stats:', error);
        // DONNÉES DE TEST temporaires en attendant que l'API Java soit réparée
        console.warn('⚠️ Utilisation de données de test');
        return [];
    }
};

// CLASSEMENT : Route via le backend Node.js
export const getLeaderboard = async (gameId) => {
    try {
        // Appel à /stats/game/{gameId} via le backend
        const response = await api.get(`/stats/game/${encodeURIComponent(gameId)}`);
        console.log(`Leaderboard ${gameId}:`, response);
        
        const payload = response.data && response.data.data ? response.data.data : response.data;
        const list = Array.isArray(payload) ? payload : [];
        
        // Normalisation
        const normalizedList = list.map(normalizeStat).filter(s => s !== null);

        // TRI MANUEL : Victoires décroissantes, puis parties jouées
        normalizedList.sort((a, b) => {
            if (b.pgs_win !== a.pgs_win) return b.pgs_win - a.pgs_win;
            return b.pgs_gameplayed - a.pgs_gameplayed;
        });

        return normalizedList;
    } catch (error) {
        console.warn(`Erreur leaderboard pour ${gameId}:`, error);
        return [];
    }
};

// Fonction fallback
export const getAllPlayerGameStats = async () => {
    return []; 
};

export default api;