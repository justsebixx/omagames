const express = require('express');
const router = express.Router();
const productController = require('../controllers/productController');
const { authenticateToken } = require('../middlewares/authMiddleware');

// Stats et categories
router.get('/stats', productController.getProductStats);
router.get('/categories', productController.getCategories);
router.get('/', productController.getAllProducts);
router.get('/:id', productController.getProductById);

// Routes protégées
router.post('/', authenticateToken, productController.createProduct);
router.put('/:id', authenticateToken, productController.updateProduct);
router.delete('/:id', authenticateToken, productController.deleteProduct);

module.exports = router;
