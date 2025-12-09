import { useState, useEffect } from "react";
import { useNavigate, useLocation } from "react-router-dom";
import logo from "../assets/Logo.png";
import fondConnexion from "../assets/fond.jpg";
import { Link } from "react-router-dom";
import "../styles/TwoFactorVerification.css";

export default function TwoFactorVerification() {
    const [code, setCode] = useState("");
    const [error, setError] = useState("");
    const [loading, setLoading] = useState(false);
    const [resending, setResending] = useState(false);
    const [countdown, setCountdown] = useState(0);
    const navigate = useNavigate();
    const location = useLocation();

    const email = location.state?.email;
    const debugCode = location.state?.debugCode;

    useEffect(() => {
        if (!email) {
            navigate("/login");
        }
    }, [email, navigate]);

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
            const { verifyLoginCode } = await import("../services/api");

            const data = await verifyLoginCode(email, code);
            console.log("Vérification réussie:", data);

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
        const value = e.target.value.replaceAll(/\D/g, "");
        if (value.length <= 6) {
            setCode(value);
        }
    };

    return (
        <div className="login-page">
            <img className="login-background" src={fondConnexion} alt="" />

            <div className="login-content">
                <div className="login-card">
                    <h1 className="login-title">Vérification en deux étapes</h1>
                    <p className="verification-info">
                        {debugCode ? (
                            <>
                                MODE DEBUG (Email non configuré)<br />
                                <strong>Votre code: {debugCode}</strong>
                            </>
                        ) : (
                            <>
                                Un code à 6 chiffres a été envoyé à<br />
                                <strong>{email}</strong>
                            </>
                        )}
                    </p>

                    {error && (
                        <div className="verification-error">
                            {error}
                        </div>
                    )}

                    <form onSubmit={handleSubmit} className="login-form">
                        <div className="form-group">
                            <label htmlFor="code">Code de vérification</label>
                            <input
                                type="text"
                                id="code"
                                className="form-input verification-code-input"
                                value={code}
                                onChange={handleCodeChange}
                                placeholder="000000"
                                maxLength={6}
                                autoComplete="off"
                                autoFocus
                                required
                            />
                        </div>

                        <button
                            type="submit"
                            className="btn-submit"
                            disabled={loading || code.length !== 6}
                        >
                            {loading ? "Vérification..." : "Vérifier"}
                        </button>
                    </form>

                    <div className="verification-resend">
                        <p className="verification-resend-text">
                            Vous n'avez pas reçu le code ?
                        </p>
                        {countdown > 0 ? (
                            <p className="verification-countdown">
                                Renvoyer dans {countdown}s
                            </p>
                        ) : (
                            <button
                                onClick={handleResend}
                                disabled={resending}
                                className="btn-resend"
                            >
                                {resending ? "Envoi..." : "Renvoyer le code"}
                            </button>
                        )}
                    </div>

                    <div className="verification-back">
                        <Link to="/login" className="verification-back-link">
                            ← Retour à la connexion
                        </Link>
                    </div>
                </div>
            </div>
        </div>
    );
}
