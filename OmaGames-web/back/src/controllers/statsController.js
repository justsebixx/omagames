/**
 * Contrôleur pour les statistiques du dashboard
 * Version avec données mockées pour développement
 */

const crypto = require('crypto');

// Fonction helper pour générer un nombre aléatoire sécurisé
const secureRandom = (min, max) => {
    return crypto.randomInt(min, max + 1);
};

// Statistiques dashboard
const getDashboardStats = async (req, res, next) => {
    try {
        console.log('Récupération des statistiques dashboard...');

        // Données mockées pour le développement
        const mockStats = {
            connectedNow: secureRandom(10, 60),
            players: {
                last24h: secureRandom(100, 300),
                lastWeek: secureRandom(400, 1200),
                last30Days: secureRandom(1000, 3000)
            },
            newRegistrations: {
                today: secureRandom(1, 16),
                lastWeek: secureRandom(20, 100),
                last30Days: secureRandom(100, 300)
            }
        };

        res.json({
            success: true,
            data: mockStats
        });
    } catch (error) {
        console.error('Erreur récupération stats dashboard:', error.message);
        next(error);
    }
};

// Nombre joueurs connectés
const getConnectedNow = async (req, res, next) => {
    try {
        const mockData = {
            count: secureRandom(10, 60),
            timestamp: new Date().toISOString()
        };

        res.json({
            success: true,
            data: mockData
        });
    } catch (error) {
        console.error('Erreur récupération joueurs connectés:', error.message);
        next(error);
    }
};

// Statistiques de connexions
// /api/stats/connections?period=24h|week|30days
const getConnectionStats = async (req, res, next) => {
    try {
        const { period = '24h' } = req.query;

        const mockCounts = {
            '24h': secureRandom(100, 300),
            'week': secureRandom(400, 1200),
            '30days': secureRandom(1000, 3000)
        };

        res.json({
            success: true,
            data: {
                period,
                count: mockCounts[period] || mockCounts['24h']
            }
        });
    } catch (error) {
        console.error('Erreur récupération stats connexions:', error.message);
        next(error);
    }
};

// Statistiques inscriptions
// /api/stats/registrations?period=today|week|30days

const getRegistrationStats = async (req, res, next) => {
    try {
        const { period = 'today' } = req.query;

        const mockCounts = {
            'today': secureRandom(1, 16),
            'week': secureRandom(20, 100),
            '30days': secureRandom(100, 300)
        };

        res.json({
            success: true,
            data: {
                period,
                count: mockCounts[period] || mockCounts['today']
            }
        });
    } catch (error) {
        console.error('Erreur récupération stats inscriptions:', error.message);
        next(error);
    }
};

module.exports = {
    getDashboardStats,
    getConnectedNow,
    getConnectionStats,
    getRegistrationStats
};
