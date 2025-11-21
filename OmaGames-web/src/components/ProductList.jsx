import { useState, useEffect } from 'react';
import { getAllProducts } from '../services/api';

/**
 * Exemple de composant React utilisant l'API
 */
function ProductList() {
    const [products, setProducts] = useState([]);
    const [loading, setLoading] = useState(true);
    const [error, setError] = useState(null);
    const [page, setPage] = useState(1);
    const [pagination, setPagination] = useState(null);

    useEffect(() => {
        fetchProducts();
    }, [page]);

    const fetchProducts = async () => {
        try {
            setLoading(true);
            setError(null);

            const data = await getAllProducts(page, 10);

            setProducts(data.data);
            setPagination(data.pagination);
        } catch (err) {
            setError(err.message || 'Erreur lors du chargement des produits');
            console.error(err);
        } finally {
            setLoading(false);
        }
    };

    if (loading) {
        return <div className="loading">Chargement des produits...</div>;
    }

    if (error) {
        return (
            <div className="error">
                <p>❌ {error}</p>
                <button onClick={fetchProducts}>Réessayer</button>
            </div>
        );
    }

    return (
        <div className="product-list">
            <h2>Nos Produits</h2>

            <div className="products-grid">
                {products.map((product) => (
                    <div key={product.id} className="product-card">
                        <h3>{product.name}</h3>
                        <p>{product.description}</p>
                        <p className="price">{product.price} €</p>
                        <button>Ajouter au panier</button>
                    </div>
                ))}
            </div>

            {pagination && (
                <div className="pagination">
                    <button
                        onClick={() => setPage(page - 1)}
                        disabled={page === 1}
                    >
                        Précédent
                    </button>

                    <span>
                        Page {pagination.page} sur {pagination.totalPages}
                    </span>

                    <button
                        onClick={() => setPage(page + 1)}
                        disabled={page === pagination.totalPages}
                    >
                        Suivant
                    </button>
                </div>
            )}
        </div>
    );
}

export default ProductList;
