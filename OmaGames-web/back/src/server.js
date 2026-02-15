// IMPORTANT: Charger dotenv EN PREMIER avant tous les autres imports
const dotenv = require('dotenv');
const path = require('path');
dotenv.config({ path: path.join(__dirname, '../../.env') });

// Maintenant on peut importer les autres modules qui utilisent process.env
const express = require('express');
const cors = require('cors');
const axios = require('axios');
const { testConnection } = require('./services/apiService');

// Création application Express
const app = express();

// Désactiver la divulgation de version Express
app.disable('x-powered-by');

// Configuration du port
const PORT = process.env.PORT || 5000;

// Middlewares globaux
app.use(cors({
    origin: '*',
    credentials: false,
    methods: ['GET', 'POST', 'PUT', 'DELETE', 'PATCH', 'OPTIONS'],
    allowedHeaders: ['Content-Type', 'Authorization']
}));

app.use(express.json());
app.use(express.urlencoded({ extended: true }));

// Middleware de logging
app.use((req, res, next) => {
    console.log(`${new Date().toISOString()} - ${req.method} ${req.path}`);
    next();
});

// Routes de santé
app.get('/', (req, res) => {
    res.json({
        message: 'Bienvenue sur l\'API OmaGames',
        version: '1.0.0',
        status: 'running',
        endpoints: {
            health: '/api/health',
            docs: '/api/docs'
        }
    });
});

app.get('/api/health', async (req, res) => {
    const apiStatus = await testConnection();
    res.json({
        status: 'OK',
        externalAPI: apiStatus ? 'Connected' : 'Disconnected',
        timestamp: new Date().toISOString(),
        uptime: process.uptime()
    });
});

// Import des routes
const authRoutes = require('./routes/authRoutes');
const userRoutes = require('./routes/userRoutes');
const productRoutes = require('./routes/productRoutes');
const playerRoutes = require('./routes/playerRoutes');
const statsRoutes = require('./routes/statsRoutes');
const messageRoutes = require('./routes/messageRoutes');

// Utilisation des routes
app.use('/api/auth', authRoutes);
app.use('/api/utilisateurs', userRoutes);
app.use('/api/products', productRoutes);
app.use('/api/players', playerRoutes);
app.use('/api/stats', statsRoutes);
app.use('/api/messages', messageRoutes);

// Proxy pour Spring Boot Actuator
const SPRING_BOOT_URL = process.env.SPRING_API_URL || 'http://87.106.90.220:8080';

app.use('/api/actuator', async (req, res) => {
    try {
        const actuatorPath = req.path;
        const url = `${SPRING_BOOT_URL}/actuator${actuatorPath}`;
        console.log(`Proxy Actuator: ${url}`);

        const response = await axios.get(url, {
            timeout: 5000,
            headers: {
                'Accept': 'application/json'
            }
        });

        res.json(response.data);
    } catch (error) {
        console.error('Erreur proxy Actuator:', error.message);
        res.status(error.response?.status || 500).json({
            success: false,
            error: 'Erreur lors de la récupération des données Actuator',
            details: error.message
        });
    }
});

// Gestion des routes non trouvées (404)
app.use((req, res) => {
    res.status(404).json({
        success: false,
        error: 'Route non trouvée',
        path: req.path,
        method: req.method
    });
});

// Middleware de gestion des erreurs globales
app.use((err, req, res, next) => {
    console.error('Erreur:', err);

    const statusCode = err.statusCode || 500;
    const message = err.message || 'Erreur serveur interne';

    res.status(statusCode).json({
        success: false,
        error: message,
        ...(process.env.NODE_ENV === 'development' && {
            stack: err.stack,
            details: err
        })
    });
});

// Démarrer le serveur
const startServer = async () => {
    try {
        const apiConnected = await testConnection();

        if (!apiConnected) {
            console.warn('Serveur démarré SANS connexion à l\'API externe');
        }

        app.listen(PORT, () => {
            console.log(`Serveur démarré sur le port ${PORT}`);
            console.log(`Environnement: ${process.env.NODE_ENV || 'development'}`);
            console.log(`URL: http://localhost:${PORT}`);
            console.log(`API externe: ${apiConnected ? 'Connectée' : 'Déconnectée'}\n`);
        });
    } catch (error) {
        console.error('Erreur lors du démarrage du serveur:', error);
        process.exit(1);
    }
};

// Gestion de l'arrêt propre
process.on('SIGTERM', () => {
    console.log('SIGTERM reçu. Fermeture du serveur...');
    process.exit(0);
});

process.on('SIGINT', () => {
    console.log('SIGINT reçu. Fermeture du serveur...');
    process.exit(0);
});

startServer();

module.exports = app;
