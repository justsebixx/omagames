const { getAllUtilisateurs, createUtilisateur, getUtilisateurById } = require('../services/apiService');
const { AppError } = require('../middlewares/errorHandler');
const { sendVerificationCode } = require('../services/emailService');
const jwt = require('jsonwebtoken');

/**
 * Contrôleur d'authentification (utilise l'API externe)
 */

// Stockage temporaire des codes de vérification (en production, utiliser Redis ou une base de données)
const verificationCodes = new Map();

// Nettoyer les codes expirés toutes les 5 minutes
setInterval(() => {
    const now = Date.now();
    for (const [email, data] of verificationCodes.entries()) {
        if (now > data.expiresAt) {
            verificationCodes.delete(email);
        }
    }
}, 5 * 60 * 1000);

/**
 * Générer un code à 6 chiffres
 */
const generateCode = () => {
    return Math.floor(100000 + Math.random() * 900000).toString();
};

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

// Connexion d'un utilisateur - Étape 1: Demander le code
const requestLoginCode = async (req, res, next) => {
    try {
        const { email, password } = req.body;

        // Récupérer tous les utilisateurs via l'API
        const response = await getAllUtilisateurs();
        const allUsers = response.data || response;
        const user = allUsers.find(u => u.email === email);

        if (!user) {
            throw new AppError('Email ou mot de passe incorrect', 401);
        }

        // Note: Vérification du mot de passe à implémenter selon votre API
        // Pour l'instant on suppose que c'est correct

        // Générer un code de vérification
        const code = generateCode();
        const expiresAt = Date.now() + 10 * 60 * 1000; // 10 minutes

        // Stocker le code avec l'email et l'ID utilisateur
        verificationCodes.set(email, {
            code,
            userId: user.userId || user.id,
            expiresAt,
            attempts: 0
        });

        // Envoyer le code (mode console ou email selon configuration)
        const mode = process.env.AUTH_2FA_MODE || 'console';
        const hasEmailConfig = process.env.EMAIL_USER && process.env.EMAIL_PASS;
        let debugInfo = undefined;
        let emailSent = false;
        
        try {
            await sendVerificationCode(email, code);
            
            // Email envoyé seulement si mode email ET configuration présente
            emailSent = (mode === 'email' && hasEmailConfig);
            
            // En mode console, on renvoie le code dans la réponse
            if (!emailSent) {
                debugInfo = { code };
            }
        } catch (emailError) {
            console.error('❌ Erreur envoi:', emailError.message);
            // En cas d'erreur, toujours afficher le code
            debugInfo = { code };
        }

        res.json({
            success: true,
            message: emailSent
                ? 'Code de vérification envoyé par email'
                : 'Code de vérification généré (vérifiez la console serveur ou la page suivante)',
            email: email,
            debug: debugInfo
        });
    } catch (error) {
        next(error);
    }
};

// Connexion d'un utilisateur - Étape 2: Vérifier le code
const verifyLoginCode = async (req, res, next) => {
    try {
        const { email, code } = req.body;

        const storedData = verificationCodes.get(email);

        if (!storedData) {
            throw new AppError('Code expiré ou invalide', 401);
        }

        // Vérifier l'expiration
        if (Date.now() > storedData.expiresAt) {
            verificationCodes.delete(email);
            throw new AppError('Code expiré', 401);
        }

        // Limiter les tentatives
        if (storedData.attempts >= 3) {
            verificationCodes.delete(email);
            throw new AppError('Trop de tentatives. Veuillez redemander un code', 429);
        }

        // Vérifier le code
        if (storedData.code !== code) {
            storedData.attempts += 1;
            throw new AppError('Code incorrect', 401);
        }

        // Code valide, supprimer le code et récupérer l'utilisateur
        verificationCodes.delete(email);
        
        const user = await getUtilisateurById(storedData.userId);

        if (!user) {
            throw new AppError('Utilisateur non trouvé', 404);
        }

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

// Connexion d'un utilisateur (ancienne méthode - garder pour compatibilité)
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
    requestLoginCode,
    verifyLoginCode,
    verifyToken
};
