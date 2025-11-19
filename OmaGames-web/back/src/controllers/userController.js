const { getAllUtilisateurs, getUtilisateurById, updateUtilisateur, deleteUtilisateur } = require('../services/apiService');
const { AppError, asyncHandler } = require('../middlewares/errorHandler');

/**
 * Récupérer tous les utilisateurs
 */
const getAllUsers = asyncHandler(async (req, res) => {
    const { page = 1, limit = 10, search = '' } = req.query;

    // Récupérer tous les utilisateurs depuis l'API
    let users = await getAllUtilisateurs();

    // Recherche par username ou email
    if (search) {
        users = users.filter(user =>
            user.username?.toLowerCase().includes(search.toLowerCase()) ||
            user.email?.toLowerCase().includes(search.toLowerCase())
        );
    }

    // Pagination
    const total = users.length;
    const startIndex = (page - 1) * limit;
    const endIndex = startIndex + parseInt(limit);
    const paginatedUsers = users.slice(startIndex, endIndex);

    res.json({
        success: true,
        data: paginatedUsers,
        pagination: {
            page: parseInt(page),
            limit: parseInt(limit),
            total,
            pages: Math.ceil(total / limit)
        }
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
    deleteUser,
    getUserStats
};
