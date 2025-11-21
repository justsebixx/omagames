import { Link } from "react-router-dom";
import { useState } from "react";
import logo from "../assets/Logo.png";
import recherche from "../assets/recherche.png";
import PlayerSearch from "../components/PlayerSearch";

export default function Dashboard() {
    const [searchQuery, setSearchQuery] = useState('');

    return (
        <div className="dashboard-container">
            <aside className="dashboard-sidebar">
                <div className="sidebar-header">
                    <Link to="/dashboard"><img src={logo} alt="OmaGames" className="sidebar-logo" /></Link>
                </div>
                
                <nav className="sidebar-nav">
                    <Link to="/dashboard/users" className="nav-item">Utilisateurs</Link>
                    <Link to="/dashboard/games" className="nav-item">Jeux / Parties</Link>
                    <Link to="/dashboard/maintenance" className="nav-item">Maintenance</Link>
                    <Link to="/dashboard/ranking" className="nav-item">Classement</Link>
                </nav>
                
                <Link to="/" className="sidebar-back">
                    ← Retour site web
                </Link>
            </aside>
            
            <main className="dashboard-main">
                <div className="dashboard-header">
                    <div className="search-bar wide">
                        <img src={recherche} alt="rechercher" className="search-icon" />
                        <input 
                            type="text" 
                            placeholder="Rechercher un joueur (nom ou tag)"
                            value={searchQuery}
                            onChange={(e) => setSearchQuery(e.target.value)}
                            className="search-input"
                        />
                    </div>
                </div>

                <div className="dashboard-content">
                    <div className="content-wrapper">
                        <header className="content-header">
                            <div>
                                <h1>Tableau de bord joueurs</h1>
                                <p>Recherchez un joueur pour afficher ses informations et statistiques</p>
                            </div>
                            <div style={{ display: 'flex', gap: 8, alignItems: 'center' }}>
                                <span className="pill">En direct</span>
                            </div>
                        </header>

                        <div>
                            <PlayerSearch searchQuery={searchQuery} setSearchQuery={setSearchQuery} />
                        </div>

                        <div className="content-actions">
                            <button className="btn-secondary">Exporter CSV</button>
                            <button className="btn-primary">Actualiser</button>
                        </div>
                    </div>
                </div>
            </main>
        </div>
    );
}
