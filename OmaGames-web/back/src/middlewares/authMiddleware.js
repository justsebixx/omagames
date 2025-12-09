const jwt = require('jsonwebtoken');

const authMiddleware = (req, res, next) => {
    try {
        // Récupérer le token depuis les headers
        const authHeader = req.headers.authorization;

        if (!authHeader || !authHeader.startsWith('Bearer ')) {
            return res.status(401).json({
                success: false,
                error: 'Token non fourni ou format invalide'
            });
        }

        const token = authHeader.split(' ')[1];

        // Vérifier le token
        const decoded = jwt.verify(token, process.env.JWT_SECRET);
        req.user = decoded;
        next();
    } catch (error) {
        if (error.name === 'TokenExpiredError') {
            return res.status(401).json({
                success: false,
                error: 'Token expiré'
            });
        }
        return res.status(401).json({
            success: false,
            error: 'Token invalide'
        });
    }
};

// Middleware pour vérifier le rôle admin
const requireAdmin = (req, res, next) => {
    try {
        if (!req.user) {
            return res.status(401).json({
                success: false,
                error: 'Non authentifié'
            });
        }

        if (req.user.role !== 'ADMIN') {
            return res.status(403).json({
                success: false,
                error: 'Accès refusé. Droits administrateur requis.'
            });
        }

        next();
    } catch (error) {
        return res.status(500).json({
            success: false,
            error: 'Erreur de vérification des droits'
        });
    }
};

module.exports = authMiddleware;
module.exports.authenticateToken = authMiddleware;
module.exports.requireAdmin = requireAdmin;
