/**
 * Middleware de gestion des erreurs centralisé
 */

class AppError extends Error {
    constructor(message, statusCode) {
        super(message);
        this.statusCode = statusCode;
        this.isOperational = true;
        Error.captureStackTrace(this, this.constructor);
    }
}

const errorHandler = (err, req, res, next) => {
    let error = { ...err };
    error.message = err.message;

    // Log de l'erreur
    console.error('❌ Erreur:', err);

    // Erreur de validation PostgreSQL
    if (err.code === '23505') {
        const message = 'Valeur dupliquée détectée';
        error = new AppError(message, 400);
    }

    // Erreur de contrainte de clé étrangère
    if (err.code === '23503') {
        const message = 'Référence invalide détectée';
        error = new AppError(message, 400);
    }

    // Erreur de syntaxe SQL
    if (err.code === '42601') {
        const message = 'Erreur de syntaxe SQL';
        error = new AppError(message, 500);
    }

    // Erreur de connexion PostgreSQL
    if (err.code === 'ECONNREFUSED') {
        const message = 'Impossible de se connecter à la base de données';
        error = new AppError(message, 503);
    }

    res.status(error.statusCode || 500).json({
        success: false,
        error: error.message || 'Erreur serveur',
        ...(process.env.NODE_ENV === 'development' && {
            stack: err.stack,
            code: err.code
        })
    });
};

const asyncHandler = (fn) => (req, res, next) => {
    Promise.resolve(fn(req, res, next)).catch(next);
};

module.exports = {
    errorHandler,
    asyncHandler,
    AppError
};
