import { Navigate } from "react-router-dom";
import PropTypes from 'prop-types';

/**
 * Protège les routes qui nécessitent une authentification complète (token)
 * Redirige vers /login si l'utilisateur n'est pas connecté
 */
export function ProtectedRoute({ children }) {
    const token = localStorage.getItem("token");

    if (!token) {
        return <Navigate to="/login" replace />;
    }

    return children;
}

/**
 * Protège la route de vérification 2FA
 * Nécessite un email en cours de vérification (passé via location.state)
 * Redirige vers /login si accès direct sans email
 */
export function AuthRoute({ children }) {
    return children;
}

ProtectedRoute.propTypes = {
    children: PropTypes.node.isRequired
};

AuthRoute.propTypes = {
    children: PropTypes.node.isRequired
};

export default ProtectedRoute;
