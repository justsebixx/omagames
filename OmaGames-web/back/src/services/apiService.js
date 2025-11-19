const axios = require('axios');
const { HttpProxyAgent } = require('http-proxy-agent');

// URL de base de l'API externe
const API_BASE_URL = 'http://87.106.90.220:8080/api';

// Détection automatique du proxy système
const proxyUrl = process.env.HTTP_PROXY || process.env.http_proxy;
const httpAgent = proxyUrl ? new HttpProxyAgent(proxyUrl) : undefined;

console.log('🔧 Configuration réseau:', {
    proxy: proxyUrl || 'Aucun proxy détecté',
    apiBaseUrl: API_BASE_URL
});

// Configuration axios pour l'API externe avec support du proxy système
const apiClient = axios.create({
    baseURL: API_BASE_URL,
    timeout: 30000, // Augmenté à 30 secondes
    headers: {
        'Content-Type': 'application/json'
    },
    httpAgent: httpAgent,
    proxy: false // Utiliser httpAgent au lieu de la config proxy d'axios
});

// Intercepteur pour logger les requêtes
apiClient.interceptors.request.use(
    (config) => {
        console.log(`🔄 API Request: ${config.method.toUpperCase()} ${config.url}`);
        return config;
    },
    (error) => {
        console.error('❌ Erreur requête API:', error);
        return Promise.reject(error);
    }
);

// Intercepteur pour logger les réponses
apiClient.interceptors.response.use(
    (response) => {
        console.log(`✅ API Response: ${response.config.url} - Status: ${response.status}`);
        return response;
    },
    (error) => {
        console.error('❌ Erreur réponse API:', error.response?.status, error.message);
        return Promise.reject(error);
    }
);

// Fonction pour tester la connexion à l'API
const testConnection = async () => {
    try {
        const response = await axios.get('http://87.106.90.220:8080/actuator/health', {
            timeout: 15000,
            proxy: false
        });
        console.log('🔗 Connexion API établie:', response.data);
        return true;
    } catch (error) {
        console.error('❌ Erreur de connexion API:', error.message);
        if (error.code === 'ECONNREFUSED') {
            console.error('   → L\'API refuse la connexion');
        } else if (error.code === 'ETIMEDOUT' || error.code === 'ECONNABORTED') {
            console.error('   → Timeout - L\'API ne répond pas assez vite');
        }
        return false;
    }
};

// ==================== UTILISATEURS ====================

const getAllUtilisateurs = async () => {
    const response = await apiClient.get('/utilisateurs');
    return response.data;
};

const getUtilisateurById = async (id) => {
    const response = await apiClient.get(`/utilisateurs/${id}`);
    return response.data;
};

const createUtilisateur = async (data) => {
    const response = await apiClient.post('/utilisateurs', data);
    return response.data;
};

const updateUtilisateur = async (id, data) => {
    const response = await apiClient.put(`/utilisateurs/${id}`, data);
    return response.data;
};

const deleteUtilisateur = async (id) => {
    const response = await apiClient.delete(`/utilisateurs/${id}`);
    return response.data;
};

// ==================== PLAYERS ====================

const getAllPlayers = async () => {
    const response = await apiClient.get('/players');
    return response.data;
};

const getPlayerById = async (id) => {
    const response = await apiClient.get(`/players/${id}`);
    return response.data;
};

const createPlayer = async (data) => {
    const response = await apiClient.post('/players', data);
    return response.data;
};

const updatePlayer = async (id, data) => {
    const response = await apiClient.put(`/players/${id}`, data);
    return response.data;
};

const deletePlayer = async (id) => {
    const response = await apiClient.delete(`/players/${id}`);
    return response.data;
};

// ==================== GAMES ====================

const getAllGames = async () => {
    const response = await apiClient.get('/games');
    return response.data;
};

const getGameById = async (id) => {
    const response = await apiClient.get(`/games/${id}`);
    return response.data;
};

const createGame = async (data) => {
    const response = await apiClient.post('/games', data);
    return response.data;
};

const updateGame = async (id, data) => {
    const response = await apiClient.put(`/games/${id}`, data);
    return response.data;
};

const deleteGame = async (id) => {
    const response = await apiClient.delete(`/games/${id}`);
    return response.data;
};

// ==================== PLAYER GAME STATS ====================

const getAllPlayerGameStats = async () => {
    const response = await apiClient.get('/player-game-stats');
    return response.data;
};

const getPlayerGameStatById = async (id) => {
    const response = await apiClient.get(`/player-game-stats/${id}`);
    return response.data;
};

// ==================== FRIENDSHIPS ====================

const getAllFriendships = async () => {
    const response = await apiClient.get('/friendships');
    return response.data;
};

const getFriendshipById = async (id) => {
    const response = await apiClient.get(`/friendships/${id}`);
    return response.data;
};

const createFriendship = async (data) => {
    const response = await apiClient.post('/friendships', data);
    return response.data;
};

const deleteFriendship = async (id) => {
    const response = await apiClient.delete(`/friendships/${id}`);
    return response.data;
};

// ==================== ITEMS ====================

const getAllItems = async () => {
    const response = await apiClient.get('/items');
    return response.data;
};

const getItemById = async (id) => {
    const response = await apiClient.get(`/items/${id}`);
    return response.data;
};

const createItem = async (data) => {
    const response = await apiClient.post('/items', data);
    return response.data;
};

const updateItem = async (id, data) => {
    const response = await apiClient.put(`/items/${id}`, data);
    return response.data;
};

const deleteItem = async (id) => {
    const response = await apiClient.delete(`/items/${id}`);
    return response.data;
};

// ==================== INVENTORY ====================

const getAllInventories = async () => {
    const response = await apiClient.get('/inventory');
    return response.data;
};

const getInventoryById = async (id) => {
    const response = await apiClient.get(`/inventory/${id}`);
    return response.data;
};

const createInventory = async (data) => {
    const response = await apiClient.post('/inventory', data);
    return response.data;
};

const updateInventory = async (id, data) => {
    const response = await apiClient.put(`/inventory/${id}`, data);
    return response.data;
};

const deleteInventory = async (id) => {
    const response = await apiClient.delete(`/inventory/${id}`);
    return response.data;
};

// ==================== CART ====================

const getAllCarts = async () => {
    const response = await apiClient.get('/cart');
    return response.data;
};

const getCartById = async (id) => {
    const response = await apiClient.get(`/cart/${id}`);
    return response.data;
};

const createCart = async (data) => {
    const response = await apiClient.post('/cart', data);
    return response.data;
};

const updateCart = async (id, data) => {
    const response = await apiClient.put(`/cart/${id}`, data);
    return response.data;
};

const deleteCart = async (id) => {
    const response = await apiClient.delete(`/cart/${id}`);
    return response.data;
};

module.exports = {
    testConnection,
    apiClient,
    // Utilisateurs
    getAllUtilisateurs,
    getUtilisateurById,
    createUtilisateur,
    updateUtilisateur,
    deleteUtilisateur,
    // Players
    getAllPlayers,
    getPlayerById,
    createPlayer,
    updatePlayer,
    deletePlayer,
    // Games
    getAllGames,
    getGameById,
    createGame,
    updateGame,
    deleteGame,
    // Player Game Stats
    getAllPlayerGameStats,
    getPlayerGameStatById,
    // Friendships
    getAllFriendships,
    getFriendshipById,
    createFriendship,
    deleteFriendship,
    // Items
    getAllItems,
    getItemById,
    createItem,
    updateItem,
    deleteItem,
    // Inventory
    getAllInventories,
    getInventoryById,
    createInventory,
    updateInventory,
    deleteInventory,
    // Cart
    getAllCarts,
    getCartById,
    createCart,
    updateCart,
    deleteCart
};
