import { Link } from "react-router-dom";
import { useState } from "react";
import PlayerSearch from "../components/PlayerSearch";
import logo from "../assets/Logo.png";
import recherche from "../assets/recherche.png";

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
                    <form onSubmit={(e) => e.preventDefault()} style={{ width: '100%', display: 'flex', justifyContent: 'center' }}>
                        <div className="search-bar">
                            <img src={recherche} alt="rechercher" className="search-icon" />
                            <input 
                                type="text" 
                                placeholder="Rechercher un joueur" 
                                className="search-input"
                                value={searchQuery}
                                onChange={(e) => setSearchQuery(e.target.value)}
                            />
                        </div>
                    </form>
                </div>
                
                <div className="dashboard-content">
                    <PlayerSearch searchQuery={searchQuery} setSearchQuery={setSearchQuery} />
                </div>
            </main>
        </div>
    );
}
