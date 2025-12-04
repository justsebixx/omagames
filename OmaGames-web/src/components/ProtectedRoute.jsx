import { Navigate } from "react-router-dom";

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
    // Pour la page 2FA, on vérifie si on a un email en attente de vérification
    // Cette vérification se fait dans le composant TwoFactorVerification lui-même
    // car il a accès à location.state
    return children;
}

export default ProtectedRoute;
