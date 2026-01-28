const { getAllUtilisateurs, createUtilisateur, getUtilisateurById, adminLogin } = require('../services/apiService');
const { AppError } = require('../middlewares/errorHandler');
const { sendVerificationCode } = require('../services/emailService');
const jwt = require('jsonwebtoken');
const crypto = require('crypto');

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

// Générer un code à 6 chiffres sécurisé
const generateCode = () => {
    const randomBytes = crypto.randomInt(100000, 1000000);
    return randomBytes.toString();
};

const register = async (req, res, next) => {
    try {
        const { username, email, password } = req.body;

        // Vérifier si l'utilisateur existe déjà
        const response = await getAllUtilisateurs();
        const allUsers = response.data || response;
        const existingUser = allUsers.find(u => u.email === email || u.username === username);

        if (existingUser) {
            throw new AppError('Utilisateur ou email déjà existant', 409);
        }

        // Créer l'utilisateur via l'API
        const newUser = await createUtilisateur({
            username,
            email,
            password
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

const requestLoginCode = async (req, res, next) => {
    try {
        const { email, password } = req.body;
        
        console.log('Tentative de connexion:', { email, passwordLength: password?.length });

        let user;
        try {
            user = await adminLogin(email, password);
            console.log('Réponse API:', user);
        } catch (loginError) {
            console.error('Erreur API:', loginError.response?.data || loginError.message);
            throw new AppError('Email ou mot de passe incorrect', 401);
        }

        if (!user) {
            throw new AppError('Email ou mot de passe incorrect', 401);
        }

        const code = generateCode();
        const expiresAt = Date.now() + 10 * 60 * 1000;

        verificationCodes.set(email, {
            code,
            userId: user.userId || user.id,
            user: user,
            expiresAt,
            attempts: 0
        });

        // Envoyer le code
        const mode = process.env.AUTH_2FA_MODE || 'console';
        const hasEmailConfig = process.env.EMAIL_USER && process.env.EMAIL_PASS;
        let debugInfo = undefined;
        let emailSent = false;

        try {
            await sendVerificationCode(email, code);

            emailSent = (mode === 'email' && hasEmailConfig);

            if (!emailSent) {
                debugInfo = { code };
            }
        } catch (emailError) {
            console.error('Erreur envoi:', emailError.message);
            debugInfo = { code };
        }

        res.json({
            success: true,
            message: emailSent
                ? 'Code de vérification envoyé par email'
                : 'Code de vérification généré',
            email: email,
            debug: debugInfo
        });
    } catch (error) {
        next(error);
    }
};

// Connexion utilisateur - Vérifier le code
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

        verificationCodes.delete(email);
        const user = storedData.user;

        if (!user) {
            throw new AppError('Session expirée, veuillez vous reconnecter', 401);
        }

        // Générer le token JWT
        const token = jwt.sign(
            { id: user.userId || user.id || email, email: email },
            process.env.JWT_SECRET,
            { expiresIn: process.env.JWT_EXPIRES_IN || '24h' }
        );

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

// Connexion d'un utilisateur
const login = async (req, res, next) => {
    try {
        const { email, password } = req.body;

        // Récupérer tous les utilisateurs via l'API
        const response = await getAllUtilisateurs();
        const allUsers = response.data || response;
        const user = allUsers.find(u => u.email === email);

        if (!user) {
            throw new AppError('Email ou mot de passe incorrect', 401);
        }

        // Générer le token JWT
        const token = jwt.sign(
            { id: user.userId || user.id, email: user.email },
            process.env.JWT_SECRET,
            { expiresIn: process.env.JWT_EXPIRES_IN || '24h' }
        );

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

const verifyToken = async (req, res, next) => {
    try {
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
