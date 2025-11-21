import axios from 'axios';

// Configuration de l'API
const API_BASE_URL = import.meta.env.VITE_API_URL || 'http://87.106.90.220:8080/api';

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

// ================ APPELS API ================

// --- Produits ---
export const getAllProducts = async (page = 1, limit = 10) => {
    const response = await api.get(`/products?page=${page}&limit=${limit}`);
    return response.data;
};
export const getProductById = async (id) => {
    const response = await api.get(`/products/${id}`);
    return response.data;
};
export const searchProducts = async (searchTerm, filters = {}) => {
    const params = new URLSearchParams({ search: searchTerm, ...filters });
    const response = await api.get(`/products/search?${params}`);
    return response.data;
};
export const createProduct = async (productData) => {
    const response = await api.post('/products', productData);
    return response.data;
};
export const updateProduct = async (id, productData) => {
    const response = await api.put(`/products/${id}`, productData);
    return response.data;
};
export const deleteProduct = async (id) => {
    const response = await api.delete(`/products/${id}`);
    return response.data;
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
        const response = await api.get(`/stats/player/${playerId}`);
        const payload = response.data && response.data.data ? response.data.data : response.data;
        const list = Array.isArray(payload) ? payload : (payload ? [payload] : []);
        return list.map(normalizeStat).filter(s => s !== null);
    } catch (error) {
        return [];
    }
};

// CLASSEMENT : On utilise la route standard et on trie en JS
// car la route /leaderboard du serveur renvoie 500
export const getLeaderboard = async (gameId) => {
    try {
        // Appel à /stats/game/{gameId} (List<PlayerGameStats>)
        const response = await api.get(`/stats/game/${encodeURIComponent(gameId)}`);
        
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