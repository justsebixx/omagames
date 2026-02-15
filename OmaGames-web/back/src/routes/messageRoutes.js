const express = require('express');
const router = express.Router();
const {
    sendMessage,
    getConversation,
    getConversations,
    markAsRead,
    deleteConversation,
    getUnreadCount,
} = require('../controllers/messageController');

// Envoyer un message
router.post('/send', sendMessage);

// Récupérer une conversation entre deux utilisateurs
router.get('/conversation/:userId/:otherUserId', getConversation);

// Récupérer toutes les conversations d'un utilisateur
router.get('/conversations/:userId', getConversations);

// Marquer les messages comme lus
router.put('/read/:userId/:otherUserId', markAsRead);

// Supprimer une conversation
router.delete('/conversation/:userId/:otherUserId', deleteConversation);

// Compter les messages non lus
router.get('/unread/:userId', getUnreadCount);

module.exports = router;
