const { getAllCarts, getCartById, createCart, updateCart, deleteCart } = require('../services/apiService');
const { AppError, asyncHandler } = require('../middlewares/errorHandler');

/**
 * Récupérer tous les paniers
 */
const getAllOrders = asyncHandler(async (req, res) => {
    const { page = 1, limit = 10 } = req.query;

    // Récupérer tous les paniers depuis l'API
    let carts = await getAllCarts();

    // Pagination
    const total = carts.length;
    const startIndex = (page - 1) * limit;
    const endIndex = startIndex + parseInt(limit);
    const paginatedCarts = carts.slice(startIndex, endIndex);

    res.json({
        success: true,
        data: paginatedCarts,
        pagination: {
            page: parseInt(page),
            limit: parseInt(limit),
            total,
            pages: Math.ceil(total / limit)
        }
    });
});

/**
 * Récupérer les paniers de l'utilisateur connecté
 */
const getMyOrders = asyncHandler(async (req, res) => {
    const userId = req.user.id;
    const { page = 1, limit = 10 } = req.query;

    // Récupérer tous les paniers et filtrer par userId
    let carts = await getAllCarts();
    carts = carts.filter(cart => cart.userId === userId);

    // Pagination
    const total = carts.length;
    const startIndex = (page - 1) * limit;
    const endIndex = startIndex + parseInt(limit);
    const paginatedCarts = carts.slice(startIndex, endIndex);

    res.json({
        success: true,
        data: paginatedCarts,
        pagination: {
            page: parseInt(page),
            limit: parseInt(limit),
            total,
            pages: Math.ceil(total / limit)
        }
    });
});

/**
 * Récupérer un panier par ID
 */
const getOrderById = asyncHandler(async (req, res) => {
    const { id } = req.params;

    const cart = await getCartById(id);

    if (!cart) {
        throw new AppError('Panier non trouvé', 404);
    }

    res.json({
        success: true,
        data: cart
    });
});

/**
 * Créer un nouveau panier
 */
const createOrder = asyncHandler(async (req, res) => {
    const userId = req.user.id;
    const cartData = req.body;

    const newCart = await createCart({
        userId,
        ...cartData
    });

    res.status(201).json({
        success: true,
        message: 'Panier créé avec succès',
        data: newCart
    });
});

/**
 * Mettre à jour un panier
 */
const updateOrderStatus = asyncHandler(async (req, res) => {
    const { id } = req.params;
    const updateData = req.body;

    const updatedCart = await updateCart(id, updateData);

    res.json({
        success: true,
        message: 'Panier mis à jour avec succès',
        data: updatedCart
    });
});

/**
 * Statistiques des paniers
 */
const getOrderStats = asyncHandler(async (req, res) => {
    const carts = await getAllCarts();

    const stats = {
        total_carts: carts.length
    };

    res.json({
        success: true,
        data: stats
    });
});

module.exports = {
    getAllOrders,
    getMyOrders,
    getOrderById,
    createOrder,
    updateOrderStatus,
    getOrderStats
};
