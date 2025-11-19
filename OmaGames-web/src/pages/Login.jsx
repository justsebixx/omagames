import { useState } from "react";
import { useNavigate } from "react-router-dom";
import logo from "../assets/Logo.png";
import fondConnexion from "../assets/fond.jpg";
import { Link } from "react-router-dom";
import { login } from "../services/api";

export default function Login() {
    const [email, setEmail] = useState("");
    const [password, setPassword] = useState("");
    const [error, setError] = useState("");
    const [loading, setLoading] = useState(false);
    const navigate = useNavigate();

    const handleSubmit = async (e) => {
        e.preventDefault();
        setError("");
        setLoading(true);

        try {
            // Appel à l'API de connexion
            const data = await login(email, password);

            console.log("Connexion réussie:", data);

            // Redirection vers le dashboard
            navigate("/dashboard");
        } catch (err) {
            console.error("Erreur de connexion:", err);
            setError(err.response?.data?.error || "Identifiant ou mot de passe incorrect");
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
                                {loading ? "Connexion..." : "Se connecter"}
                            </button>
                        </div>
                    </form>
                </div>
            </div>
        </div>
    );
}
