const nodemailer = require('nodemailer');
const fs = require('fs');
const path = require('path');

// Charger le template HTML
const getEmailTemplate = (code) => {
    const templatePath = path.join(__dirname, '../templates/verification-code-email.html');
    let template = fs.readFileSync(templatePath, 'utf-8');
    
    return template
        .replace('{{CODE}}', code)
        .replace('{{YEAR}}', new Date().getFullYear());
};

// Configuration mail
const createTransporter = () => {
    if (!process.env.EMAIL_USER || !process.env.EMAIL_PASS) {
        throw new Error('Configuration SMTP manquante');
    }

    return nodemailer.createTransport({
        host: process.env.EMAIL_HOST || 'smtp.gmail.com',
        port: Number.parseInt(process.env.EMAIL_PORT) || 587,
        secure: false,
        auth: {
            user: process.env.EMAIL_USER,
            pass: process.env.EMAIL_PASS
        },
        tls: {
            rejectUnauthorized: false
        }
    });
};

// Envoie le code de vérification
const sendVerificationCode = async (email, code) => {
    const mode = process.env.AUTH_2FA_MODE || 'console';
    const hasEmailConfig = process.env.EMAIL_USER && process.env.EMAIL_PASS;
    
    if (mode === 'console' || !hasEmailConfig) {
        console.log('CODE DE VÉRIFICATION 2FA');
        console.log(`Email: ${email}`);
        console.log(`Code:  ${code}`);
        console.log(`Expire dans: 10 minutes`);
        if (mode === 'email' && !hasEmailConfig) {
            console.warn('Mode email activé mais configuration SMTP manquante!');
            console.log(`Configurez EMAIL_USER et EMAIL_PASS dans .env`);
        }
        console.log(`${'='.repeat(60)}\n`);
        return;
    }

    try {
        const transporter = createTransporter();

        const mailOptions = {
            from: `"OmaGames" <${process.env.EMAIL_USER}>`,
            to: email,
            subject: 'Code de vérification - OmaGames',
            html: getEmailTemplate(code),
            text: `
OmaGames - Code de vérification

Bonjour,

Vous avez demandé à vous connecter à votre compte OmaGames.
Utilisez le code ci-dessous pour finaliser votre connexion :

CODE: ${code}

Ce code expire dans 10 minutes.

Si vous n'avez pas demandé ce code, ignorez cet email et vérifiez la sécurité de votre compte.

© ${new Date().getFullYear()} OmaGames. Tous droits réservés.
            `
        };

        const info = await transporter.sendMail(mailOptions);
        console.log(`Email envoyé avec succès à ${email}`);
        console.log(`   Message ID: ${info.messageId}`);
        return info;
    } catch (error) {
        console.error('Erreur lors de l\'envoi de l\'email:', error.message);
        throw new Error(`Impossible d'envoyer l'email: ${error.message}`);
    }
};

// Vérifie si la connexion SMTP fonctionne
const verifyEmailConfig = async () => {
    try {
        const transporter = createTransporter();
        await transporter.verify();
        console.log('Configuration email valide');
        return true;
    } catch (error) {
        console.error('Configuration email invalide:', error.message);
        return false;
    }
};

module.exports = {
    sendVerificationCode,
    verifyEmailConfig
};