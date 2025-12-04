import { useState, useEffect } from "react";
import { useNavigate, useLocation } from "react-router-dom";
import logo from "../assets/Logo.png";
import fondConnexion from "../assets/fond.jpg";
import { Link } from "react-router-dom";
import { requestLoginCode } from "../services/api";

export default function Login() {
    const [email, setEmail] = useState("");
    const [password, setPassword] = useState("");
    const [error, setError] = useState("");
    const [loading, setLoading] = useState(false);
    const navigate = useNavigate();
    const location = useLocation();

    // Afficher un message si redirigé depuis la vérification
    useEffect(() => {
        if (location.state?.message) {
            setError(location.state.message);
        }
    }, [location.state]);

    const handleSubmit = async (e) => {
        e.preventDefault();
        setError("");
        setLoading(true);

        try {
            // Appel à l'API pour demander un code de vérification
            const data = await requestLoginCode(email, password);

            console.log("Code envoyé:", data);

            // Si le code est en mode debug (email non configuré), l'afficher
            if (data.debug?.code) {
                alert(`MODE DEBUG: Votre code est ${data.debug.code}\n\nConfigurer EMAIL_USER et EMAIL_PASS dans le fichier .env pour recevoir les codes par email.`);
            }

            // Redirection vers la page de vérification 2FA
            navigate("/verify-2fa", { state: { email, debugCode: data.debug?.code } });
        } catch (err) {
            console.error("Erreur de connexion:", err);
            setError(
                err.response?.data?.error || 
                err.response?.data?.message ||
                "Identifiant ou mot de passe incorrect"
            );
        } finally {
            setLoading(false);
        }
    };

    return (
        <div className="login-page">
            <img className="login-background" src={fondConnexion} alt="" />

            <div className="login-content">
                <img className="login-logo" src={logo} alt="OmaGames" />

                <div className="login-card">
                    <h1 className="login-title">Connexion</h1>
                    <p style={{ 
                        textAlign: 'center', 
                        color: '#718096', 
                        marginBottom: '20px',
                        fontSize: '14px'
                    }}>
                        🔒 Connexion sécurisée avec code par email
                    </p>

                    {error && (
                        <div style={{
                            padding: '10px',
                            marginBottom: '15px',
                            backgroundColor: '#ff000020',
                            border: '1px solid #ff0000',
                            borderRadius: '5px',
                            color: '#ff0000'
                        }}>
                            {error}
                        </div>
                    )}

                    <form onSubmit={handleSubmit} className="login-form">
                        <div className="form-group">
                            <label htmlFor="email" className="form-label">Email</label>
                            <input
                                type="email"
                                id="email"
                                className="form-input"
                                value={email}
                                onChange={(e) => setEmail(e.target.value)}
                                placeholder="votre.email@exemple.com"
                                required
                            />
                        </div>

                        <div className="form-group">
                            <label htmlFor="password" className="form-label">Mot de Passe</label>
                            <input
                                type="password"
                                id="password"
                                className="form-input"
                                value={password}
                                onChange={(e) => setPassword(e.target.value)}
                                placeholder="Mot de passe"
                                required
                            />
                        </div>

                        <div className="form-actions">
                            <Link to="/" className="btn-secondary">Retour</Link>
                            <button
                                type="submit"
                                className="btn-primary"
                                disabled={loading}
                            >
                                {loading ? "Envoi du code..." : "Envoyer le code"}
                            </button>
                        </div>
                    </form>
                </div>
            </div>
        </div>
    );
}
