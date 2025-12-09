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

// Instance axios séparée pour les appels Spring Boot Actuator
const SPRING_BOOT_URL = import.meta.env.VITE_SPRING_BOOT_URL || 'http://87.106.90.220:8080';
const actuatorApi = axios.create({
    baseURL: SPRING_BOOT_URL,
    timeout: 10000,
    headers: {
        'Content-Type': 'application/json'
    }
});

// Intercepteur Token pour actuatorApi
actuatorApi.interceptors.request.use(
    (config) => {
        const token = localStorage.getItem('token');
        if (token) config.headers.Authorization = `Bearer ${token}`;
        return config;
    },
    (error) => Promise.reject(error)
);

// Intercepteur Token pour api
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

// Récupérer tous les utilisateurs
export const getAllUsers = async (page = 1, limit = 10) => {
    try {
        const response = await api.get(`/utilisateurs`);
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
        user_id: item.user_id || item.userId,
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
        const response = await api.get(`/players/user/${userId}`); //c'est comme ça dans l'api, donc pas de /utilisateurs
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
        const response = await api.delete(`/utilisateurs/${userId}`);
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

// Demander un code de vérification par email (2FA)
export const requestLoginCode = async (email, password) => {
    const response = await api.post('/auth/request-code', { email, password });
    return response.data;
};

// Vérifier le code et se connecter (2FA)
export const verifyLoginCode = async (email, code) => {
    const response = await api.post('/auth/verify-code', { email, code });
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
    return normalizePlayer(response.data?.data || response.data);
};
export const getPlayerById = async (playerId) => {
    const response = await api.get(`/players/${encodeURIComponent(playerId)}`);
    if (!response.data) {
        console.warn('Aucune donnée reçue pour playerId:', playerId);
        return null;
    }
    return normalizePlayer(response.data.data || response.data);
};
export const getPlayerByUsertag = async (usertag) => {
    const response = await api.get(`/players/usertag/${encodeURIComponent(usertag)}`);
    return normalizePlayer(response.data?.data || response.data);
};
export const updatePlayer = async (id, data) => {
    return api.put(`/players/${id}`, data);
};
export const deletePlayer = async (playerId, userId) => {
    return api.delete(`/players/${playerId}`) && api.delete(`/utilisateurs/${userId}`);
};

// Récupérer tous les joueurs
export const getAllPlayers = async () => {
    try {
        const response = await api.get('/players');
        const payload = response.data;
        const list = Array.isArray(payload) ? payload : (payload ? [payload] : []);
        return list.map(normalizePlayer).filter(p => p !== null);
    } catch (error) {
        console.error('Erreur lors de la récupération de tous les joueurs:', error);
        return [];
    }
};

// ================ STATS & CLASSEMENT (CORRIGÉ) ================

// Récupère les stats personnelles d'un joueur
export const getPlayerGameStats = async (playerId) => {
    try {
        const response = await api.get(`/stats/player/${playerId}`);
        const payload = response.data && response.data.data ? response.data.data : response.data;
        const list = Array.isArray(payload) ? payload : (payload ? [payload] : []);
        const normalized = list.map(normalizeStat).filter(s => s !== null);

        return normalized;
    } catch (error) {
        console.error('Erreur lors de la récupération des stats:', error);
        return [];
    }
};

// CLASSEMENT : Récupère le classement pour un jeu via la nouvelle route
export const getLeaderboard = async (gameId) => {
    try {
        console.log(`📊 Récupération du classement pour gameId: ${gameId}`);

        // Récupérer tous les joueurs avec size=Integer.MAX_VALUE
        const response = await api.get(`/stats/dashboard/leaderboard/${gameId}?size=2147483647`);
        const payload = response.data?.data || response.data;

        // La nouvelle API retourne data.content
        const leaderboardArray = payload?.content || payload?.leaderboard || payload;

        // Si c'est un tableau, on le retourne
        if (Array.isArray(leaderboardArray)) {
            console.log(`✅ ${leaderboardArray.length} joueurs dans le classement pour ${gameId}`);
            return leaderboardArray;
        }

        console.log(`✅ 0 joueurs dans le classement pour ${gameId}`);
        return [];
    } catch (error) {
        console.error(`Erreur leaderboard pour ${gameId}:`, error);
        return [];
    }
};

// Fonction fallback
export const getAllPlayerGameStats = async () => {
    return [];
};

// ================ SERVICE MAINTENANCE ================

export const maintenanceService = {
    // Récupérer l'état complet du système via Spring Boot Actuator (via proxy Node.js)
    getSystemStatus: async () => {
        try {
            // Appeler le proxy Node.js qui redirige vers Spring Boot (évite CORS)
            const healthResponse = await api.get('/actuator/health');
            const health = healthResponse.data;

            // Construire la réponse avec les données d'Actuator
            const components = {
                api: {
                    status: 'healthy',
                    uptime: 0,
                    version: '1.0.0',
                    responseTime: 0
                },
                redis: {
                    status: health?.components?.redis?.status === 'UP' ? 'healthy' : 'down',
                    uptime: health?.components?.redis?.details?.uptime || 0,
                    memoryUsed: health?.components?.redis?.details?.memory?.used || 0,
                    connections: health?.components?.redis?.details?.connections?.active || 0,
                    keys: health?.components?.redis?.details?.keys?.total || 0,
                    hitRate: 0,
                    hits: 0,
                    misses: 0,
                    opsPerSec: 0
                },
                postgresql: {
                    status: health?.components?.db?.status === 'UP' ? 'healthy' : 'down',
                    uptime: health?.components?.db?.details?.uptime || 0,
                    version: health?.components?.db?.details?.database || health?.components?.db?.details?.version || 'PostgreSQL',
                    activeConnections: 0,
                    databaseSize: health?.components?.db?.details?.size || 0,
                    activeQueries: 0,
                    avgQueryTime: 0,
                    transactionsPerSec: 0,
                    deadlocks: 0
                },
                springboot: {
                    status: health?.status === 'UP' ? 'healthy' : 'down',
                    uptime: 0,
                    version: '3.2.0',
                    activeThreads: 0,
                    memoryUsed: 0,
                    responseTime: 0
                }
            };

            // Enrichir avec les métriques spécifiques via proxy Node.js
            try {
                const [jvmMemory, jvmMemoryMax, jvmThreads, uptime, systemCpu, processCpu, hikariConnections] = await Promise.all([
                    api.get('/actuator/metrics/jvm.memory.used').catch(() => null),
                    api.get('/actuator/metrics/jvm.memory.max').catch(() => null),
                    api.get('/actuator/metrics/jvm.threads.live').catch(() => null),
                    api.get('/actuator/metrics/process.uptime').catch(() => null),
                    api.get('/actuator/metrics/system.cpu.usage').catch(() => null),
                    api.get('/actuator/metrics/process.cpu.usage').catch(() => null),
                    api.get('/actuator/metrics/hikaricp.connections.active').catch(() => null)
                ]);

                // Spring Boot
                if (jvmMemory?.data?.measurements?.[0]) {
                    components.springboot.memoryUsed = jvmMemory.data.measurements[0].value;
                }
                if (jvmThreads?.data?.measurements?.[0]) {
                    components.springboot.activeThreads = Math.round(jvmThreads.data.measurements[0].value);
                }
                if (uptime?.data?.measurements?.[0]) {
                    components.springboot.uptime = Math.round(uptime.data.measurements[0].value);
                }

                // PostgreSQL (HikariCP)
                if (hikariConnections?.data?.measurements?.[0]) {
                    components.postgresql.activeConnections = Math.round(hikariConnections.data.measurements[0].value);
                }

                // Redis Cache - données non disponibles depuis Actuator
                // On garde les valeurs par défaut (0) définies dans components.redis                // CPU usage
                const cpuUsage = systemCpu?.data?.measurements?.[0]?.value || processCpu?.data?.measurements?.[0]?.value || 0;
                const cpuPercent = Math.round(cpuUsage * 100);

                // Memory usage
                const memUsed = jvmMemory?.data?.measurements?.[0]?.value || 0;
                const memMax = jvmMemoryMax?.data?.measurements?.[0]?.value || 0;
                const memPercent = memMax > 0 ? Math.round((memUsed / memMax) * 100) : 0;

                const metrics = {
                    cpu: {
                        usage: cpuPercent,
                        cores: navigator.hardwareConcurrency || 0
                    },
                    memory: {
                        total: memMax,
                        used: memUsed,
                        free: memMax - memUsed,
                        usagePercent: memPercent
                    },
                    uptime: components.springboot.uptime,
                    requests: {
                        total: 0,
                        perMinute: 0,
                        successRate: 100,
                        avgResponseTime: 0,
                        errors4xx: 0,
                        errors5xx: 0
                    }
                };

                const performance = {
                    cpu: metrics.cpu,
                    memory: metrics.memory,
                    redis: {
                        hitRate: components.redis.hitRate,
                        hits: components.redis.hits,
                        misses: components.redis.misses,
                        opsPerSec: 0
                    },
                    postgresql: {
                        activeQueries: 0,
                        avgQueryTime: 0,
                        transactionsPerSec: 0,
                        deadlocks: 0
                    }
                };

                // Déterminer l'état global
                const allStatuses = Object.values(components).map(c => c.status);
                const overallStatus = allStatuses.some(s => s === 'down' || s === 'error')
                    ? 'error'
                    : 'healthy';

                // Générer des alertes
                const alerts = [];
                if (cpuPercent > 80) {
                    alerts.push({
                        severity: 'warning',
                        title: 'Utilisation CPU élevée',
                        message: `L'utilisation du CPU est de ${cpuPercent}%`,
                        timestamp: new Date().toISOString()
                    });
                }
                if (memPercent > 85) {
                    alerts.push({
                        severity: 'warning',
                        title: 'Utilisation mémoire élevée',
                        message: `La mémoire utilisée est de ${memPercent}%`,
                        timestamp: new Date().toISOString()
                    });
                }

                return {
                    overall: {
                        status: overallStatus,
                        timestamp: new Date().toISOString()
                    },
                    components,
                    metrics,
                    performance,
                    alerts
                };

            } catch (err) {
                console.error('Impossible de récupérer certaines métriques:', err);

                // Retour par défaut en cas d'erreur
                const allStatuses = Object.values(components).map(c => c.status);
                const overallStatus = allStatuses.some(s => s === 'down' || s === 'error')
                    ? 'error'
                    : 'healthy';

                return {
                    overall: {
                        status: overallStatus,
                        timestamp: new Date().toISOString()
                    },
                    components,
                    metrics: {
                        cpu: { usage: 0, cores: 0 },
                        memory: { total: 0, used: 0, free: 0, usagePercent: 0 },
                        uptime: 0,
                        requests: {
                            total: 0,
                            perMinute: 0,
                            successRate: 100,
                            avgResponseTime: 0,
                            errors4xx: 0,
                            errors5xx: 0
                        }
                    },
                    performance: {
                        cpu: { usage: 0, cores: 0 },
                        memory: { total: 0, used: 0, free: 0, usagePercent: 0 },
                        redis: { hitRate: 0, hits: 0, misses: 0, opsPerSec: 0 },
                        postgresql: { activeQueries: 0, avgQueryTime: 0, transactionsPerSec: 0, deadlocks: 0 }
                    },
                    alerts: []
                };
            }
        } catch (error) {
            console.error('Erreur lors de la récupération du status système:', error);
            throw error;
        }
    }
};

export default api;