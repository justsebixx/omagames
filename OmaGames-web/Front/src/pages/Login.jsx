import { useState } from "react";
import logo from "../assets/Logo.png";
import fondConnexion from "../assets/fond.jpg";
import { Link } from "react-router-dom";

export default function Login() {
    const [pseudo, setPseudo] = useState("");

    const handleSubmit = (e) => {
        e.preventDefault();
        // Logique de connexion à implémenter
        console.log("Connexion avec:", pseudo);
    };

    return (
        <div className="login-page">
            <img className="login-background" src={fondConnexion} alt="" />
            
            <div className="login-content">
                <img className="login-logo" src={logo} alt="OmaGames" />
                
                <div className="login-card">
                    <h1 className="login-title">Connexion</h1>
                    
                    <form onSubmit={handleSubmit} className="login-form">
                        <div className="form-group">
                            <label htmlFor="pseudo" className="form-label">Identifiant</label>
                            <input
                                type="text"
                                id="pseudo"
                                className="form-input"
                                value={pseudo}
                                onChange={(e) => setPseudo(e.target.value)}
                                placeholder="Identifiant"
                                required
                            /><label htmlFor="pseudo" className="form-label">Mot de Passe</label>
                            <input
                                type="text"
                                id="pseudo"
                                className="form-input"
                                value={pseudo}
                                onChange={(e) => setPseudo(e.target.value)}
                                placeholder="Mot de passe"
                                required
                            />
                        </div>
                        
                        <div className="form-actions">
                            <Link to="/" className="btn-secondary">Retour</Link>
                            <button type="submit" className="btn-primary">Se connecter</button>
                        </div>
                    </form>
                </div>
            </div>
        </div>
    );
}
