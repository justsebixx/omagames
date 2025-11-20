import axios from 'axios';

// Configuration de base pour les appels API
const API_BASE_URL = import.meta.env.VITE_API_URL;

// Instance axios configurée
const api = axios.create({
    baseURL: API_BASE_URL,
    timeout: 10000,
    headers: {
        'Content-Type': 'application/json'
    }
});

// Intercepteur pour ajouter le token JWT automatiquement
api.interceptors.request.use(
    (config) => {
        const token = localStorage.getItem('token');
        if (token) {
            config.headers.Authorization = `Bearer ${token}`;
        }
        return config;
    },
    (error) => {
        return Promise.reject(error);
    }
);

// Intercepteur pour gérer les erreurs globalement
api.interceptors.response.use(
    (response) => response,
    (error) => {
        if (error.response?.status === 401) {
            // Token expiré ou invalide
            localStorage.removeItem('token');
            window.location.href = '/login';
        }
        return Promise.reject(error);
    }
);

// ================ EXEMPLES D'APPELS API ================

// Récupérer tous les utilisateurs
export const getAllUsers = async (page = 1, limit = 10) => {
    try {
        const response = await api.get(`/utilisateurs`);
        console.log('Réponse API utilisateurs:', response);
        return response.data;
    } catch (error) {
        console.error('Erreur lors de la récupération des utilisateurs:', error);
        throw error;
    }
};

// Récupérer un produit par ID
export const getProductById = async (id) => {
    try {
        const response = await api.get(`/products/${id}`);
        return response.data;
    } catch (error) {
        console.error('Erreur lors de la récupération du produit:', error);
        throw error;
    }
};

// Rechercher des produits
export const searchProducts = async (searchTerm, filters = {}) => {
    try {
        const params = new URLSearchParams({
            search: searchTerm,
            ...filters
        });
        const response = await api.get(`/products/search?${params}`);
        return response.data;
    } catch (error) {
        console.error('Erreur lors de la recherche:', error);
        throw error;
    }
};

// Créer un nouveau produit
export const createProduct = async (productData) => {
    try {
        const response = await api.post('/products', productData);
        return response.data;
    } catch (error) {
        console.error('Erreur lors de la création du produit:', error);
        throw error;
    }
};

// Mettre à jour un produit
export const updateProduct = async (id, productData) => {
    try {
        const response = await api.put(`/products/${id}`, productData);
        return response.data;
    } catch (error) {
        console.error('Erreur lors de la mise à jour du produit:', error);
        throw error;
    }
};

// Supprimer un produit
export const deleteProduct = async (id) => {
    try {
        const response = await api.delete(`/products/${id}`);
        return response.data;
    } catch (error) {
        console.error('Erreur lors de la suppression du produit:', error);
        throw error;
    }
};

// ================ AUTHENTIFICATION ================

// Connexion utilisateur
export const login = async (email, password) => {
    try {
        const response = await api.post('/auth/login', { email, password });
        if (response.data.token) {
            localStorage.setItem('token', response.data.token);
            localStorage.setItem('user', JSON.stringify(response.data.user));
        }
        return response.data;
    } catch (error) {
        console.error('Erreur lors de la connexion:', error);
        throw error;
    }
};

// Inscription utilisateur
export const register = async (userData) => {
    try {
        const response = await api.post('/auth/register', userData);
        return response.data;
    } catch (error) {
        console.error('Erreur lors de l\'inscription:', error);
        throw error;
    }
};

// Déconnexion
export const logout = () => {
    localStorage.removeItem('token');
    localStorage.removeItem('user');
    window.location.href = '/login';
};

// Vérifier l'état de santé de l'API
export const checkHealth = async () => {
    try {
        const response = await api.get('/health');
        return response.data;
    } catch (error) {
        console.error('Erreur lors de la vérification de l\'API:', error);
        throw error;
    }
};

export default api;
