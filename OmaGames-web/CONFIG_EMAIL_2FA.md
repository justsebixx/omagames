# 📧 Configuration de l'envoi d'emails pour la 2FA

## Mode Console (par défaut) - Aucune configuration nécessaire

Par défaut, le code s'affiche uniquement dans la console serveur.

Dans `.env` :
```env
AUTH_2FA_MODE=console
```

✅ Parfait pour le développement !

---

## Mode Email - Configuration Gmail

Pour envoyer de vrais emails, vous devez configurer un compte Gmail.

### Étape 1 : Créer un mot de passe d'application Gmail

1. Allez sur https://myaccount.google.com/security
2. Activez la **"Validation en deux étapes"** si ce n'est pas déjà fait
3. Cherchez **"Mots de passe des applications"**
4. Créez un nouveau mot de passe :
   - Application : **Mail**
   - Appareil : **Autre (nom personnalisé)** → Nommez-le "OmaGames"
5. Copiez le mot de passe de 16 caractères généré (format : `xxxx xxxx xxxx xxxx`)

### Étape 2 : Configurer le fichier .env

```env
AUTH_2FA_MODE=email

EMAIL_HOST=smtp.gmail.com
EMAIL_PORT=587
EMAIL_USER=votre.email@gmail.com
EMAIL_PASS=xxxx xxxx xxxx xxxx
```

⚠️ **Important** : 
- N'utilisez JAMAIS votre mot de passe Gmail normal
- Utilisez uniquement le mot de passe d'application
- Le fichier `.env` ne doit JAMAIS être commité sur Git

### Étape 3 : Redémarrer le serveur

```bash
cd back
npm run dev
```

### Étape 4 : Tester

1. Connectez-vous sur l'application
2. Vérifiez la console serveur pour voir :
   ```
   ✅ Email envoyé avec succès à user@example.com
      Message ID: <...>
   ```
3. Vérifiez votre boîte email (et les spams si besoin)
4. Le code arrive généralement en **quelques secondes**

---

## Délai de réception

- **Gmail/Outlook** : Généralement instantané (< 10 secondes)
- **Si retard** : Vérifiez les spams ou la configuration SMTP

---

## Dépannage

### "Configuration SMTP manquante"
→ Vérifiez que `EMAIL_USER` et `EMAIL_PASS` sont bien renseignés dans `.env`

### "Invalid login"
→ Vérifiez que vous utilisez un mot de passe d'application, pas votre mot de passe normal

### "Something went wrong"
→ Vérifiez que la validation en 2 étapes est activée sur votre compte Gmail

### Aucun email reçu
1. Vérifiez les spams
2. Vérifiez la console serveur pour les erreurs
3. Testez avec un autre email

---

## Autres fournisseurs d'emails

### Outlook/Hotmail
```env
EMAIL_HOST=smtp-mail.outlook.com
EMAIL_PORT=587
EMAIL_USER=votre.email@outlook.com
EMAIL_PASS=votre_mot_de_passe
```

### Yahoo
```env
EMAIL_HOST=smtp.mail.yahoo.com
EMAIL_PORT=587
EMAIL_USER=votre.email@yahoo.com
EMAIL_PASS=votre_mot_de_passe_application
```

---

## Retour au mode console

Pour désactiver l'envoi d'emails :

```env
AUTH_2FA_MODE=console
```

Ou videz simplement `EMAIL_USER` et `EMAIL_PASS`.
