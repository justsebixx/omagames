const { getAllUtilisateurs, getUtilisateurById, updateUtilisateur, deleteUtilisateur } = require('../services/apiService');
const { AppError, asyncHandler } = require('../middlewares/errorHandler');

/**
 * Récupérer tous les utilisateurs
 */
const getAllUsers = asyncHandler(async (req, res) => {
    const { search = '' } = req.query;

    // Récupérer tous les utilisateurs depuis l'API
    const response = await getAllUtilisateurs();
    let users = Array.isArray(response) ? response : (response.data || []);

    // Recherche par username ou email
    if (search) {
        users = users.filter(user =>
            user.username?.toLowerCase().includes(search.toLowerCase()) ||
            user.email?.toLowerCase().includes(search.toLowerCase())
        );
    }

    // Retourner tous les utilisateurs (pagination côté frontend)
    res.json({
        success: true,
        data: users,
        total: users.length
    });
});

/**
 * Récupérer un utilisateur par ID
 */
const getUserById = asyncHandler(async (req, res) => {
    const { id } = req.params;

    const user = await getUtilisateurById(id);

    if (!user) {
        throw new AppError('Utilisateur non trouvé', 404);
    }

    res.json({
        success: true,
        data: user
    });
});

/**
 * Récupérer le profil de l'utilisateur connecté
 */
const getProfile = asyncHandler(async (req, res) => {
    const userId = req.user.id;

    const user = await getUtilisateurById(userId);

    if (!user) {
        throw new AppError('Utilisateur non trouvé', 404);
    }

    res.json({
        success: true,
        data: user
    });
});

/**
 * Mettre à jour le profil
 */
const updateProfile = asyncHandler(async (req, res) => {
    const userId = req.user.id;
    const { username, email } = req.body;

    if (!username && !email) {
        throw new AppError('Aucune donnée à mettre à jour', 400);
    }

    const updatedUser = await updateUtilisateur(userId, { username, email });

    res.json({
        success: true,
        message: 'Profil mis à jour avec succès',
        data: updatedUser
    });
});

/**
 * Mettre à jour un utilisateur par ID (pour admin)
 */
const updateUser = asyncHandler(async (req, res) => {
    const { id } = req.params;
    const { email, phone, birthDate, location } = req.body;

    const updateData = {};
    if (email !== undefined) updateData.email = email;
    if (phone !== undefined) updateData.phone = phone;
    if (birthDate !== undefined) updateData.birth_date = birthDate;
    if (location !== undefined) updateData.location = location;

    if (Object.keys(updateData).length === 0) {
        throw new AppError('Aucune donnée à mettre à jour', 400);
    }

    const updatedUser = await updateUtilisateur(id, updateData);

    res.json({
        success: true,
        message: 'Utilisateur mis à jour avec succès',
        data: updatedUser
    });
});

/**
 * Supprimer un utilisateur
 */
const deleteUser = asyncHandler(async (req, res) => {
    const { id } = req.params;

    await deleteUtilisateur(id);

    res.json({
        success: true,
        message: 'Utilisateur supprimé avec succès'
    });
});

/**
 * Statistiques des utilisateurs
 */
const getUserStats = asyncHandler(async (req, res) => {
    const users = await getAllUtilisateurs();

    const now = new Date();
    const oneWeekAgo = new Date(now.getTime() - 7 * 24 * 60 * 60 * 1000);
    const oneMonthAgo = new Date(now.getTime() - 30 * 24 * 60 * 60 * 1000);

    const stats = {
        total_users: users.length,
        new_this_week: users.filter(u => new Date(u.created_at) >= oneWeekAgo).length,
        new_this_month: users.filter(u => new Date(u.created_at) >= oneMonthAgo).length
    };

    res.json({
        success: true,
        data: stats
    });
});

module.exports = {
    getAllUsers,
    getUserById,
    getProfile,
    updateProfile,
    updateUser,
    deleteUser,
    getUserStats
};
