const { getAllGames, getGameById, createGame, updateGame, deleteGame } = require('../services/apiService');
const { AppError, asyncHandler } = require('../middlewares/errorHandler');

/**
 * Récupérer tous les jeux
 */
const getAllProducts = asyncHandler(async (req, res) => {
    const { page = 1, limit = 10, search = '' } = req.query;

    // Récupérer tous les jeux depuis l'API
    let games = await getAllGames();

    // Recherche par nom
    if (search) {
        games = games.filter(game =>
            game.name?.toLowerCase().includes(search.toLowerCase()) ||
            game.description?.toLowerCase().includes(search.toLowerCase())
        );
    }

    // Pagination
    const total = games.length;
    const startIndex = (page - 1) * limit;
    const endIndex = startIndex + parseInt(limit);
    const paginatedGames = games.slice(startIndex, endIndex);

    res.json({
        success: true,
        data: paginatedGames,
        pagination: {
            page: parseInt(page),
            limit: parseInt(limit),
            total,
            pages: Math.ceil(total / limit)
        }
    });
});

/**
 * Récupérer un jeu par ID
 */
const getProductById = asyncHandler(async (req, res) => {
    const { id } = req.params;

    const game = await getGameById(id);

    if (!game) {
        throw new AppError('Jeu non trouvé', 404);
    }

    res.json({
        success: true,
        data: game
    });
});

/**
 * Créer un nouveau jeu
 */
const createProduct = asyncHandler(async (req, res) => {
    const { name, description } = req.body;

    if (!name) {
        throw new AppError('Le nom est obligatoire', 400);
    }

    const newGame = await createGame({ name, description });

    res.status(201).json({
        success: true,
        message: 'Jeu créé avec succès',
        data: newGame
    });
});

/**
 * Mettre à jour un jeu
 */
const updateProduct = asyncHandler(async (req, res) => {
    const { id } = req.params;
    const { name, description } = req.body;

    if (!name && !description) {
        throw new AppError('Aucune donnée à mettre à jour', 400);
    }

    const updatedGame = await updateGame(id, { name, description });

    res.json({
        success: true,
        message: 'Jeu mis à jour avec succès',
        data: updatedGame
    });
});

/**
 * Supprimer un jeu
 */
const deleteProduct = asyncHandler(async (req, res) => {
    const { id } = req.params;

    await deleteGame(id);

    res.json({
        success: true,
        message: 'Jeu supprimé avec succès'
    });
});

/**
 * Récupérer les catégories de jeux
 */
const getCategories = asyncHandler(async (req, res) => {
    const games = await getAllGames();

    // Extraire les catégories uniques (si disponibles dans l'API)
    const categories = [...new Set(games.map(g => g.category).filter(Boolean))];

    res.json({
        success: true,
        data: categories.map(cat => ({ category: cat, count: games.filter(g => g.category === cat).length }))
    });
});

/**
 * Statistiques des jeux
 */
const getProductStats = asyncHandler(async (req, res) => {
    const games = await getAllGames();

    const stats = {
        total_games: games.length
    };

    res.json({
        success: true,
        data: stats
    });
});

module.exports = {
    getAllProducts,
    getProductById,
    createProduct,
    updateProduct,
    deleteProduct,
    getCategories,
    getProductStats
};
