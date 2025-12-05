/**
 * Contrôleur pour les statistiques du dashboard
 * Version avec données mockées pour développement
 */

/**
 * Récupère toutes les statistiques pour le dashboard
 * @route GET /api/stats/dashboard
 */
const getDashboardStats = async (req, res, next) => {
    try {
        console.log('📊 Récupération des statistiques dashboard...');

        // Données mockées pour le développement
        const mockStats = {
            connectedNow: Math.floor(Math.random() * 50) + 10, // Entre 10 et 60
            players: {
                last24h: Math.floor(Math.random() * 200) + 100, // Entre 100 et 300
                lastWeek: Math.floor(Math.random() * 800) + 400, // Entre 400 et 1200
                last30Days: Math.floor(Math.random() * 2000) + 1000 // Entre 1000 et 3000
            },
            newRegistrations: {
                today: Math.floor(Math.random() * 15) + 1, // Entre 1 et 16
                lastWeek: Math.floor(Math.random() * 80) + 20, // Entre 20 et 100
                last30Days: Math.floor(Math.random() * 200) + 100 // Entre 100 et 300
            }
        };

        res.json({
            success: true,
            data: mockStats
        });
    } catch (error) {
        console.error('❌ Erreur récupération stats dashboard:', error.message);
        next(error);
    }
};

/**
 * Récupère le nombre de joueurs connectés actuellement
 * @route GET /api/stats/connected-now
 */
const getConnectedNow = async (req, res, next) => {
    try {
        const mockData = {
            count: Math.floor(Math.random() * 50) + 10,
            timestamp: new Date().toISOString()
        };

        res.json({
            success: true,
            data: mockData
        });
    } catch (error) {
        console.error('❌ Erreur récupération joueurs connectés:', error.message);
        next(error);
    }
};

/**
 * Récupère les statistiques de connexion par période
 * @route GET /api/stats/connections?period=24h|week|30days
 */
const getConnectionStats = async (req, res, next) => {
    try {
        const { period = '24h' } = req.query;

        const mockCounts = {
            '24h': Math.floor(Math.random() * 200) + 100,
            'week': Math.floor(Math.random() * 800) + 400,
            '30days': Math.floor(Math.random() * 2000) + 1000
        };

        res.json({
            success: true,
            data: {
                period,
                count: mockCounts[period] || mockCounts['24h']
            }
        });
    } catch (error) {
        console.error('❌ Erreur récupération stats connexions:', error.message);
        next(error);
    }
};

/**
 * Récupère les statistiques d'inscriptions
 * @route GET /api/stats/registrations?period=today|week|30days
 */
const getRegistrationStats = async (req, res, next) => {
    try {
        const { period = 'today' } = req.query;

        const mockCounts = {
            'today': Math.floor(Math.random() * 15) + 1,
            'week': Math.floor(Math.random() * 80) + 20,
            '30days': Math.floor(Math.random() * 200) + 100
        };

        res.json({
            success: true,
            data: {
                period,
                count: mockCounts[period] || mockCounts['today']
            }
        });
    } catch (error) {
        console.error('❌ Erreur récupération stats inscriptions:', error.message);
        next(error);
    }
};

module.exports = {
    getDashboardStats,
    getConnectedNow,
    getConnectionStats,
    getRegistrationStats
};
