const nodemailer = require('nodemailer');

/**
 * Service d'envoi d'emails
 */

/**
 * Créer un transporteur SMTP configuré
 */
const createTransporter = () => {
    if (!process.env.EMAIL_USER || !process.env.EMAIL_PASS) {
        throw new Error('Configuration SMTP manquante');
    }

    return nodemailer.createTransport({
        host: process.env.EMAIL_HOST || 'smtp.gmail.com',
        port: parseInt(process.env.EMAIL_PORT) || 587,
        secure: false, // true pour port 465, false pour 587
        auth: {
            user: process.env.EMAIL_USER,
            pass: process.env.EMAIL_PASS
        },
        tls: {
            rejectUnauthorized: false
        }
    });
};

/**
 * Envoyer un code de vérification par email
 * @param {string} email - Email du destinataire (l'utilisateur qui se connecte)
 * @param {string} code - Code de vérification à 6 chiffres
 * @returns {Promise<void>}
 */
const sendVerificationCode = async (email, code) => {
    // Vérifier le mode configuré
    const mode = process.env.AUTH_2FA_MODE || 'console';
    const hasEmailConfig = process.env.EMAIL_USER && process.env.EMAIL_PASS;
    
    // Mode console ou configuration manquante
    if (mode === 'console' || !hasEmailConfig) {
        console.log(`\n${'='.repeat(60)}`);
        console.log('📧 CODE DE VÉRIFICATION 2FA');
        console.log(`${'='.repeat(60)}`);
        console.log(`Email: ${email}`);
        console.log(`Code:  ${code}`);
        console.log(`Expire dans: 10 minutes`);
        if (mode === 'email' && !hasEmailConfig) {
            console.log(`⚠️  Mode email activé mais configuration SMTP manquante!`);
            console.log(`   Configurez EMAIL_USER et EMAIL_PASS dans .env`);
        }
        console.log(`${'='.repeat(60)}\n`);
        return;
    }

    // Mode email avec configuration valide
    try {
        const transporter = createTransporter();

        const mailOptions = {
            from: `"OmaGames" <${process.env.EMAIL_USER}>`,
            to: email,
            subject: 'Code de vérification - OmaGames',
            html: `
                <!DOCTYPE html>
                <html>
                <head>
                    <style>
                        body {
                            font-family: Arial, sans-serif;
                            line-height: 1.6;
                            color: #333;
                            max-width: 600px;
                            margin: 0 auto;
                            padding: 20px;
                        }
                        .header {
                            background-color: #4299e1;
                            color: white;
                            padding: 20px;
                            text-align: center;
                            border-radius: 5px 5px 0 0;
                        }
                        .content {
                            background-color: #f7fafc;
                            padding: 30px;
                            border: 1px solid #e2e8f0;
                            border-top: none;
                        }
                        .code-box {
                            background-color: white;
                            border: 2px dashed #4299e1;
                            padding: 20px;
                            text-align: center;
                            margin: 20px 0;
                            border-radius: 5px;
                        }
                        .code {
                            font-size: 32px;
                            font-weight: bold;
                            color: #4299e1;
                            letter-spacing: 5px;
                            font-family: 'Courier New', monospace;
                        }
                        .footer {
                            background-color: #2d3748;
                            color: #a0aec0;
                            padding: 20px;
                            text-align: center;
                            font-size: 12px;
                            border-radius: 0 0 5px 5px;
                        }
                        .warning {
                            color: #e53e3e;
                            font-size: 14px;
                            margin-top: 15px;
                        }
                    </style>
                </head>
                <body>
                    <div class="header">
                        <h1>🎮 OmaGames</h1>
                    </div>
                    <div class="content">
                        <h2>Code de vérification</h2>
                        <p>Bonjour,</p>
                        <p>Vous avez demandé à vous connecter à votre compte OmaGames. Utilisez le code ci-dessous pour finaliser votre connexion :</p>
                        
                        <div class="code-box">
                            <div class="code">${code}</div>
                        </div>
                        
                        <p><strong>Ce code expire dans 10 minutes.</strong></p>
                        
                        <p class="warning">
                            ⚠️ Si vous n'avez pas demandé ce code, ignorez cet email et vérifiez la sécurité de votre compte.
                        </p>
                    </div>
                    <div class="footer">
                        <p>© ${new Date().getFullYear()} OmaGames. Tous droits réservés.</p>
                        <p>Cet email a été envoyé automatiquement, merci de ne pas y répondre.</p>
                    </div>
                </body>
                </html>
            `,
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
        console.log(`✅ Email envoyé avec succès à ${email}`);
        console.log(`   Message ID: ${info.messageId}`);
        return info;
    } catch (error) {
        console.error('❌ Erreur lors de l\'envoi de l\'email:', error.message);
        throw new Error(`Impossible d'envoyer l'email: ${error.message}`);
    }
};

/**
 * Vérifier la configuration email
 * @returns {Promise<boolean>}
 */
const verifyEmailConfig = async () => {
    try {
        const transporter = createTransporter();
        await transporter.verify();
        console.log('✅ Configuration email valide');
        return true;
    } catch (error) {
        console.error('❌ Configuration email invalide:', error.message);
        return false;
    }
};

module.exports = {
    sendVerificationCode,
    verifyEmailConfig
};
