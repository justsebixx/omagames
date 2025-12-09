// Middlewares de validation des données

const { AppError } = require('./errorHandler');

// Validation des champs requis
const validateRequired = (fields) => {
    return (req, res, next) => {
        const missingFields = [];

        fields.forEach(field => {
            if (!req.body[field]) {
                missingFields.push(field);
            }
        });

        if (missingFields.length > 0) {
            return next(new AppError(
                `Champs requis manquants: ${missingFields.join(', ')}`,
                400
            ));
        }

        next();
    };
};

// Validation d'email
const validateEmail = (email) => {
    const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
    if (email.length > 254) return false;
    return emailRegex.test(email);
};

// Validation de numéro de téléphone français
const validatePhone = (phone) => {
    const phoneRegex = /^(?:(?:\+|00)33|0)\s*[1-9](?:[\s.-]*\d{2}){4}$/;
    return phoneRegex.test(phone);
};

// Validation d'ID PostgreSQL
const validateId = (req, res, next) => {
    const id = Number.parseInt(req.params.id);

    if (Number.isNaN(id) || id <= 0) {
        return next(new AppError('ID invalide', 400));
    }

    req.params.id = id;
    next();
};

const sanitizeInput = (input) => {
    if (typeof input === 'string') {
        return input.trim();
    }
    return input;
};

module.exports = {
    validateRequired,
    validateEmail,
    validatePhone,
    validateId,
    sanitizeInput
};
