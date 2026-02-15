const fs = require('fs');
const path = require('path');
const crypto = require('crypto');

// Fichier de persistance des messages
const DATA_DIR = path.join(__dirname, '../../data');
const MESSAGES_FILE = path.join(DATA_DIR, 'messages.json');

// S'assurer que le dossier data existe
if (!fs.existsSync(DATA_DIR)) {
    fs.mkdirSync(DATA_DIR, { recursive: true });
}

// Charger les messages depuis le fichier
const loadMessages = () => {
    try {
        if (fs.existsSync(MESSAGES_FILE)) {
            const data = fs.readFileSync(MESSAGES_FILE, 'utf-8');
            return JSON.parse(data);
        }
    } catch (e) {
        console.error('Erreur lecture messages:', e.message);
    }
    return [];
};

// Sauvegarder les messages dans le fichier
const saveMessages = (messages) => {
    try {
        fs.writeFileSync(MESSAGES_FILE, JSON.stringify(messages, null, 2), 'utf-8');
    } catch (e) {
        console.error('Erreur sauvegarde messages:', e.message);
    }
};

// Envoyer un message
const sendMessage = async (req, res) => {
    try {
        const { senderId, senderName, receiverId, receiverName, message } = req.body;

        if (!senderId || !receiverId || !message) {
            return res.status(400).json({
                success: false,
                message: 'senderId, receiverId et message sont requis',
            });
        }

        const newMessage = {
            _id: crypto.randomUUID(),
            senderId,
            senderName: senderName || 'Utilisateur',
            receiverId,
            receiverName: receiverName || 'Utilisateur',
            message: message.trim(),
            isRead: false,
            createdAt: new Date().toISOString(),
        };

        const messages = loadMessages();
        messages.push(newMessage);
        saveMessages(messages);

        console.log(`💬 Message envoyé: ${senderName} → ${receiverName}`);

        res.status(201).json({
            success: true,
            message: 'Message envoyé',
            data: newMessage,
        });
    } catch (error) {
        console.error('Erreur envoi message:', error);
        res.status(500).json({
            success: false,
            message: 'Erreur serveur lors de l\'envoi du message',
        });
    }
};

// Récupérer une conversation entre deux utilisateurs
const getConversation = async (req, res) => {
    try {
        const { userId, otherUserId } = req.params;
        const limit = parseInt(req.query.limit) || 100;
        const skip = parseInt(req.query.skip) || 0;

        const messages = loadMessages();

        const conversation = messages
            .filter(
                (m) =>
                    (m.senderId === userId && m.receiverId === otherUserId) ||
                    (m.senderId === otherUserId && m.receiverId === userId)
            )
            .sort((a, b) => new Date(a.createdAt) - new Date(b.createdAt))
            .slice(skip, skip + limit);

        res.json({
            success: true,
            data: conversation,
        });
    } catch (error) {
        console.error('Erreur récupération conversation:', error);
        res.status(500).json({
            success: false,
            message: 'Erreur serveur',
        });
    }
};

// Récupérer toutes les conversations d'un utilisateur
const getConversations = async (req, res) => {
    try {
        const { userId } = req.params;
        const messages = loadMessages();

        // Trouver tous les interlocuteurs
        const conversationMap = new Map();

        messages
            .filter((m) => m.senderId === userId || m.receiverId === userId)
            .sort((a, b) => new Date(a.createdAt) - new Date(b.createdAt))
            .forEach((m) => {
                const otherUserId = m.senderId === userId ? m.receiverId : m.senderId;
                const otherUserName = m.senderId === userId ? m.receiverName : m.senderName;

                const existing = conversationMap.get(otherUserId);
                const isUnread = m.receiverId === userId && !m.isRead;

                conversationMap.set(otherUserId, {
                    _id: otherUserId,
                    otherUserName: otherUserName || 'Utilisateur',
                    lastMessage: m.message,
                    lastMessageDate: m.createdAt,
                    unreadCount: (existing?.unreadCount || 0) + (isUnread ? 1 : 0),
                });
            });

        const conversations = Array.from(conversationMap.values()).sort(
            (a, b) => new Date(b.lastMessageDate) - new Date(a.lastMessageDate)
        );

        res.json({
            success: true,
            data: conversations,
        });
    } catch (error) {
        console.error('Erreur récupération conversations:', error);
        res.status(500).json({
            success: false,
            message: 'Erreur serveur',
        });
    }
};

// Marquer les messages comme lus
const markAsRead = async (req, res) => {
    try {
        const { userId, otherUserId } = req.params;
        const messages = loadMessages();

        let updated = 0;
        messages.forEach((m) => {
            if (m.senderId === otherUserId && m.receiverId === userId && !m.isRead) {
                m.isRead = true;
                updated++;
            }
        });

        saveMessages(messages);

        res.json({
            success: true,
            message: `${updated} message(s) marqué(s) comme lu(s)`,
        });
    } catch (error) {
        console.error('Erreur marquage lu:', error);
        res.status(500).json({
            success: false,
            message: 'Erreur serveur',
        });
    }
};

// Supprimer une conversation
const deleteConversation = async (req, res) => {
    try {
        const { userId, otherUserId } = req.params;
        let messages = loadMessages();

        const before = messages.length;
        messages = messages.filter(
            (m) =>
                !(
                    (m.senderId === userId && m.receiverId === otherUserId) ||
                    (m.senderId === otherUserId && m.receiverId === userId)
                )
        );

        saveMessages(messages);

        res.json({
            success: true,
            message: `${before - messages.length} message(s) supprimé(s)`,
        });
    } catch (error) {
        console.error('Erreur suppression conversation:', error);
        res.status(500).json({
            success: false,
            message: 'Erreur serveur',
        });
    }
};

// Compter les messages non lus
const getUnreadCount = async (req, res) => {
    try {
        const { userId } = req.params;
        const messages = loadMessages();

        const count = messages.filter(
            (m) => m.receiverId === userId && !m.isRead
        ).length;

        res.json({
            success: true,
            data: { count },
        });
    } catch (error) {
        console.error('Erreur comptage non lus:', error);
        res.status(500).json({
            success: false,
            message: 'Erreur serveur',
        });
    }
};

module.exports = {
    sendMessage,
    getConversation,
    getConversations,
    markAsRead,
    deleteConversation,
    getUnreadCount,
};
