const express = require('express');
const router = express.Router();
const { register, login, requestLoginCode, verifyLoginCode, verifyToken } = require('../controllers/authController');
const { validateRequired } = require('../middlewares/validator');
const { asyncHandler } = require('../middlewares/errorHandler');
const authMiddleware = require('../middlewares/authMiddleware');

/**
 * Routes d'authentification
 */

// @route   POST /api/auth/register
// @desc    Inscription d'un nouvel utilisateur
// @access  Public
router.post(
    '/register',
    validateRequired(['username', 'email', 'password']),
    asyncHandler(register)
);

// @route   POST /api/auth/login
// @desc    Connexion d'un utilisateur (ancienne méthode, sans 2FA)
// @access  Public
router.post(
    '/login',
    validateRequired(['email', 'password']),
    asyncHandler(login)
);

// @route   POST /api/auth/request-code
// @desc    Demander un code de vérification par email (2FA)
// @access  Public
router.post(
    '/request-code',
    validateRequired(['email', 'password']),
    asyncHandler(requestLoginCode)
);

// @route   POST /api/auth/verify-code
// @desc    Vérifier le code et se connecter (2FA)
// @access  Public
router.post(
    '/verify-code',
    validateRequired(['email', 'code']),
    asyncHandler(verifyLoginCode)
);

// @route   GET /api/auth/verify
// @desc    Vérifier le token et récupérer les infos utilisateur
// @access  Private
router.get('/verify', authMiddleware, asyncHandler(verifyToken));

module.exports = router;
