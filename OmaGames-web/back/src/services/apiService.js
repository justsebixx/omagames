const axios = require('axios');
const { HttpProxyAgent } = require('http-proxy-agent');

// URL de base de l'API externe
const API_BASE_URL = 'http://87.106.90.220:8080/api';

// Détection automatique du proxy système
const proxyUrl = process.env.HTTP_PROXY || process.env.http_proxy;
const httpAgent = proxyUrl ? new HttpProxyAgent(proxyUrl) : undefined;

console.log('Configuration réseau:', {
    proxy: proxyUrl || 'Aucun proxy détecté',
    apiBaseUrl: API_BASE_URL
});

// Configuration axios pour l'API
const apiClient = axios.create({
    baseURL: API_BASE_URL,
    timeout: 30000,
    headers: {
        'Content-Type': 'application/json'
    },
    httpAgent: httpAgent,
    proxy: false
});

const API_ADMIN_TOKEN = process.env.API_ADMIN_TOKEN;

if (!API_ADMIN_TOKEN)
    console.warn('API_ADMIN_TOKEN non défini - les appels API authentifiés échoueront');

apiClient.interceptors.request.use(
    (config) => {
        console.log(`API Request: ${config.method.toUpperCase()} ${config.url}`);

        if (API_ADMIN_TOKEN && !config.url.includes('/auth') && !config.url.includes('/actuator')) {
            config.headers.Authorization = `Bearer ${API_ADMIN_TOKEN}`;
            console.log('  → Token JWT ajouté');
        }

        return config;
    },
    (error) => {
        console.error('Erreur requête API:', error);
        return Promise.reject(error);
    }
);

// Intercepteur pour logger les réponses
apiClient.interceptors.response.use(
    (response) => {
        console.log(`API Response: ${response.config.url} - Status: ${response.status}`);
        return response;
    },
    (error) => {
        console.error('Erreur réponse API:', error.response?.status, error.message);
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
        console.log('Connexion API établie:', response.data);
        return true;
    } catch (error) {
        console.error('Erreur de connexion API:', error.message);
        if (error.code === 'ECONNREFUSED') {
            console.error('   → L\'API refuse la connexion');
        } else if (error.code === 'ETIMEDOUT' || error.code === 'ECONNABORTED') {
            console.error('   → Timeout - L\'API ne répond pas assez vite');
        }
        return false;
    }
};

// --- DONNÉES DE SECOURS LOCALES
const MOCK_PLAYERS = [
    {
        playerId: "45212d3a-4076-4270-bdbd-348d1687d668",
        userId: "d363c180-1396-47b1-bccc-6e980fa46654",
        username: "ccocktont",
        userTag: "ccocktont#1069",
        creationDate: "2020-03-30",
        lastConnection: "2014-07-12",
        inGame: false
    }
];

// Helper pour retourner la réponse ou le fallback
function unwrapOrMock(promiseFn, mockValue) {
    return promiseFn().catch((err) => {
        console.warn('Requête vers API externe échouée, utilisation du mock local', err.message);
        return mockValue;
    });
}

// ==================== UTILISATEURS ====================

const getAllUtilisateurs = async () => {
    return unwrapOrMock(() => apiClient.get('/utilisateurs').then(r => r.data), []);
};

const getUtilisateurById = async (id) => {
    return unwrapOrMock(() => apiClient.get(`/utilisateurs/${id}`).then(r => r.data?.data || r.data), null);
};

const getUtilisateurByEmail = async (email) => {
    return unwrapOrMock(() => apiClient.get(`/utilisateurs/email/${email}`).then(r => r.data?.data || r.data), null);
};

const createUtilisateur = async (data) => {
    return unwrapOrMock(() => apiClient.post('/utilisateurs', data).then(r => r.data), data);
};

const updateUtilisateur = async (id, data) => {
    return unwrapOrMock(() => apiClient.put(`/utilisateurs/${id}`, data).then(r => r.data), data);
};

const deleteUtilisateur = async (id) => {
    return unwrapOrMock(() => apiClient.delete(`/utilisateurs/${id}`).then(r => r.data), { deleted: id });
};

// ==================== PLAYERS ====================

const getAllPlayers = async () => {
    return unwrapOrMock(() => apiClient.get('/players').then(r => r.data), MOCK_PLAYERS);
};

const getPlayerById = async (id) => {
    return unwrapOrMock(() => apiClient.get(`/players/${id}`).then(r => r.data), MOCK_PLAYERS.find(p => p.playerId === id) || null);
};

const createPlayer = async (data) => {
    return unwrapOrMock(() => apiClient.post('/players', data).then(r => r.data), Object.assign({ playerId: Date.now().toString() }, data));
};

const updatePlayer = async (id, data) => {
    return unwrapOrMock(() => apiClient.put(`/players/${id}`, data).then(r => r.data), Object.assign({ playerId: id }, data));
};

const deletePlayer = async (id) => {
    return unwrapOrMock(() => apiClient.delete(`/players/${id}`).then(r => r.data), { deleted: id });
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
    const response = await apiClient.get('/stats');
    return response.data;
};

const getPlayerGameStatById = async (id) => {
    const response = await apiClient.get(`/stats/${id}`);
    return response.data;
};

const getPlayerGameStatsByPlayerId = async (playerId) => {
    const response = await apiClient.get(`/stats/player/${playerId}`);
    return response.data;
};

const getPlayerGameStatsByGameId = async (gameId) => {
    const response = await apiClient.get(`/stats/game/${gameId}`);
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

// ==================== Connection Admin ====================

const adminLogin = async (email, password) => {
    const response = await apiClient.post(`/admin/login`, { email, password });
    return response.data;
}

module.exports = {
    testConnection,
    apiClient,
    // Utilisateurs
    getAllUtilisateurs,
    getUtilisateurById,
    getUtilisateurByEmail,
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
    getPlayerGameStatsByPlayerId,
    getPlayerGameStatsByGameId,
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
    deleteCart,
    // Auth
    adminLogin
};
