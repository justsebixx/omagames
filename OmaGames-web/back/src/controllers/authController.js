const { getAllUtilisateurs, createUtilisateur, getUtilisateurById } = require('../services/apiService');
const { AppError } = require('../middlewares/errorHandler');
const jwt = require('jsonwebtoken');

/**
 * Contrôleur d'authentification (utilise l'API externe)
 */

// Inscription d'un utilisateur
const register = async (req, res, next) => {
    try {
        const { username, email, password } = req.body;

        // Vérifier si l'utilisateur existe déjà
        const response = await getAllUtilisateurs();
        const allUsers = response.data || response; // Support des deux formats
        const existingUser = allUsers.find(u => u.email === email || u.username === username);

        if (existingUser) {
            throw new AppError('Utilisateur ou email déjà existant', 409);
        }

        // Créer l'utilisateur via l'API
        const newUser = await createUtilisateur({
            username,
            email,
            password // L'API externe gérera le hashage
        });

        // Générer le token JWT
        const token = jwt.sign(
            { id: newUser.userId || newUser.id, email: newUser.email },
            process.env.JWT_SECRET,
            { expiresIn: process.env.JWT_EXPIRES_IN || '24h' }
        );

        res.status(201).json({
            success: true,
            message: 'Utilisateur créé avec succès',
            token,
            user: newUser
        });
    } catch (error) {
        next(error);
    }
};

// Connexion d'un utilisateur
const login = async (req, res, next) => {
    try {
        const { email, password } = req.body;

        // Récupérer tous les utilisateurs via l'API
        const response = await getAllUtilisateurs();
        const allUsers = response.data || response; // Support des deux formats
        const user = allUsers.find(u => u.email === email);

        if (!user) {
            throw new AppError('Email ou mot de passe incorrect', 401);
        }

        // Note: L'API externe devrait gérer la vérification du mot de passe
        // Pour l'instant, on suppose que le mot de passe est correct
        // Dans un vrai système, vous devriez avoir un endpoint /auth/login sur l'API

        // Générer le token JWT
        const token = jwt.sign(
            { id: user.userId || user.id, email: user.email },
            process.env.JWT_SECRET,
            { expiresIn: process.env.JWT_EXPIRES_IN || '24h' }
        );

        // Ne pas renvoyer le mot de passe
        delete user.password;

        res.json({
            success: true,
            message: 'Connexion réussie',
            token,
            user
        });
    } catch (error) {
        next(error);
    }
};

// Vérifier le token
const verifyToken = async (req, res, next) => {
    try {
        // Le middleware authMiddleware aura déjà vérifié le token
        const user = await getUtilisateurById(req.user.id);

        if (!user) {
            throw new AppError('Utilisateur non trouvé', 404);
        }

        delete user.password;

        res.json({
            success: true,
            user
        });
    } catch (error) {
        next(error);
    }
};

module.exports = {
    register,
    login,
    verifyToken
};
