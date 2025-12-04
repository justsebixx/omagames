import { useState, useEffect } from "react";
import { useNavigate, useLocation } from "react-router-dom";
import logo from "../assets/Logo.png";
import fondConnexion from "../assets/fond.jpg";
import { Link } from "react-router-dom";

export default function TwoFactorVerification() {
    const [code, setCode] = useState("");
    const [error, setError] = useState("");
    const [loading, setLoading] = useState(false);
    const [resending, setResending] = useState(false);
    const [countdown, setCountdown] = useState(0);
    const navigate = useNavigate();
    const location = useLocation();
    
    // Récupérer l'email et le code debug depuis la navigation
    const email = location.state?.email;
    const debugCode = location.state?.debugCode;

    // Rediriger vers login si pas d'email
    useEffect(() => {
        if (!email) {
            navigate("/login");
        }
    }, [email, navigate]);

    // Compte à rebours pour le renvoi
    useEffect(() => {
        if (countdown > 0) {
            const timer = setTimeout(() => setCountdown(countdown - 1), 1000);
            return () => clearTimeout(timer);
        }
    }, [countdown]);

    const handleSubmit = async (e) => {
        e.preventDefault();
        setError("");

        if (code.length !== 6) {
            setError("Le code doit contenir 6 chiffres");
            return;
        }

        setLoading(true);

        try {
            // Import dynamique pour éviter les dépendances circulaires
            const { verifyLoginCode } = await import("../services/api");
            
            const data = await verifyLoginCode(email, code);
            console.log("Vérification réussie:", data);

            // Redirection vers le dashboard
            navigate("/dashboard");
        } catch (err) {
            console.error("Erreur de vérification:", err);
            setError(
                err.response?.data?.error || 
                err.response?.data?.message ||
                "Code incorrect ou expiré"
            );
        } finally {
            setLoading(false);
        }
    };

    const handleResend = async () => {
        if (countdown > 0) return;

        setResending(true);
        setError("");

        try {
            const { requestLoginCode } = await import("../services/api");
            
            // On a besoin du password, mais on ne l'a pas stocké
            // Pour simplifier, on redirige vers login
            navigate("/login", { 
                state: { 
                    message: "Veuillez vous reconnecter pour recevoir un nouveau code" 
                } 
            });
        } catch (err) {
            console.error("Erreur lors du renvoi:", err);
            setError("Impossible de renvoyer le code");
        } finally {
            setResending(false);
        }
    };

    const handleCodeChange = (e) => {
        const value = e.target.value.replace(/\D/g, ""); // Seulement des chiffres
        if (value.length <= 6) {
            setCode(value);
        }
    };

    return (
        <div className="login-page">
            <img className="login-background" src={fondConnexion} alt="" />

            <div className="login-content">
                <img className="login-logo" src={logo} alt="OmaGames" />

                <div className="login-card">
                    <h1 className="login-title">Vérification en deux étapes</h1>
                    <p style={{ 
                        textAlign: 'center', 
                        color: '#718096', 
                        marginBottom: '20px',
                        fontSize: '14px'
                    }}>
                        {debugCode ? (
                            <>
                                ⚠️ MODE DEBUG (Email non configuré)<br />
                                <strong style={{ color: '#2d3748' }}>Votre code: {debugCode}</strong>
                            </>
                        ) : (
                            <>
                                Un code à 6 chiffres a été envoyé à<br />
                                <strong style={{ color: '#2d3748' }}>{email}</strong>
                            </>
                        )}
                    </p>

                    {error && (
                        <div style={{
                            padding: '10px',
                            marginBottom: '15px',
                            backgroundColor: '#ff000020',
                            color: '#c53030',
                            borderRadius: '5px',
                            textAlign: 'center',
                            fontSize: '14px'
                        }}>
                            {error}
                        </div>
                    )}

                    <form onSubmit={handleSubmit} className="login-form">
                        <div className="form-group">
                            <label htmlFor="code">Code de vérification</label>
                            <input
                                type="text"
                                id="code"
                                className="form-input"
                                value={code}
                                onChange={handleCodeChange}
                                placeholder="000000"
                                maxLength={6}
                                autoComplete="off"
                                autoFocus
                                style={{
                                    textAlign: 'center',
                                    fontSize: '24px',
                                    letterSpacing: '8px',
                                    fontFamily: 'monospace'
                                }}
                                required
                            />
                        </div>

                        <button 
                            type="submit" 
                            className="btn-submit"
                            disabled={loading || code.length !== 6}
                            style={{
                                opacity: (loading || code.length !== 6) ? 0.6 : 1,
                                cursor: (loading || code.length !== 6) ? 'not-allowed' : 'pointer'
                            }}
                        >
                            {loading ? "Vérification..." : "Vérifier"}
                        </button>
                    </form>

                    <div style={{ 
                        marginTop: '20px', 
                        textAlign: 'center',
                        fontSize: '14px'
                    }}>
                        <p style={{ color: '#718096', marginBottom: '10px' }}>
                            Vous n'avez pas reçu le code ?
                        </p>
                        {countdown > 0 ? (
                            <p style={{ color: '#a0aec0' }}>
                                Renvoyer dans {countdown}s
                            </p>
                        ) : (
                            <button
                                onClick={handleResend}
                                disabled={resending}
                                style={{
                                    background: 'none',
                                    border: 'none',
                                    color: '#4299e1',
                                    cursor: resending ? 'not-allowed' : 'pointer',
                                    textDecoration: 'underline',
                                    fontSize: '14px',
                                    opacity: resending ? 0.6 : 1
                                }}
                            >
                                {resending ? "Envoi..." : "Renvoyer le code"}
                            </button>
                        )}
                    </div>

                    <div style={{ 
                        marginTop: '30px', 
                        textAlign: 'center',
                        paddingTop: '20px',
                        borderTop: '1px solid #e2e8f0'
                    }}>
                        <Link 
                            to="/login" 
                            style={{ 
                                color: '#4299e1',
                                textDecoration: 'none',
                                fontSize: '14px'
                            }}
                        >
                            ← Retour à la connexion
                        </Link>
                    </div>
                </div>
            </div>
        </div>
    );
}
