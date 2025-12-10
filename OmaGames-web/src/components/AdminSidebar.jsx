import { Link } from "react-router-dom";
import PropTypes from 'prop-types';
import logo from "../assets/Logo.png";

export default function AdminSidebar({ activeItem = "" }) {
    return (
        <aside className="dashboard-sidebar">
            <div className="sidebar-header">
                <Link to="/dashboard">
                    <img src={logo} alt="OmaGames" className="sidebar-logo" />
                </Link>
            </div>

            <nav className="sidebar-nav">
                <Link 
                    to="/dashboard/users" 
                    className={`nav-item ${activeItem === "users" ? "active" : ""}`}
                >
                    Utilisateurs
                </Link>
                <Link 
                    to="/dashboard/games" 
                    className={`nav-item ${activeItem === "games" ? "active" : ""}`}
                >
                    Jeux / Parties
                </Link>
                <Link 
                    to="/dashboard/maintenance" 
                    className={`nav-item ${activeItem === "maintenance" ? "active" : ""}`}
                >
                    Maintenance
                </Link>
                <Link 
                    to="/dashboard/ranking" 
                    className={`nav-item ${activeItem === "ranking" ? "active" : ""}`}
                >
                    Classement
                </Link>
            </nav>

            <Link to="/" className="sidebar-back">
                ← Retour site web
            </Link>
        </aside>
    );
}

AdminSidebar.propTypes = {
    activeItem: PropTypes.string
};
