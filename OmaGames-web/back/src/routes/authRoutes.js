const express = require('express');
const router = express.Router();
const { register, login, requestLoginCode, verifyLoginCode, verifyToken, generateQRSession, checkQRStatus, approveQRLogin } = require('../controllers/authController');
const { validateRequired } = require('../middlewares/validator');
const { asyncHandler } = require('../middlewares/errorHandler');
const authMiddleware = require('../middlewares/authMiddleware');

// --- Authentification ---

// Inscription
router.post(
    '/register',
    validateRequired(['username', 'email', 'password']),
    asyncHandler(register)
);

// Connexion simple
router.post(
    '/login',
    validateRequired(['email', 'password']),
    asyncHandler(login)
);

// 2FA : Demander le code
router.post(
    '/request-code',
    validateRequired(['email', 'password']),
    asyncHandler(requestLoginCode)
);

// 2FA : Valider le code
router.post(
    '/verify-code',
    validateRequired(['email', 'code']),
    asyncHandler(verifyLoginCode)
);

// Vérifier si connecté
router.get('/verify', authMiddleware, asyncHandler(verifyToken));

// --- QR Code Login ---
router.post('/qr/generate', asyncHandler(generateQRSession));
router.get('/qr/status/:sessionId', asyncHandler(checkQRStatus));
router.post('/qr/approve', validateRequired(['sessionId', 'secret']), asyncHandler(approveQRLogin));

module.exports = router;