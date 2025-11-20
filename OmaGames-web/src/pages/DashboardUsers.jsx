import { Link } from "react-router-dom";
import logo from "../assets/Logo.png";
import recherche from "../assets/recherche.png";
import React, { useState, useEffect } from 'react';
import { getAllUsers } from '../services/api';

export default function DashboardUsers() {
    const [users, setUsers] = useState([]);
    const [loading, setLoading] = useState(true);
    const [error, setError] = useState(null);
    const [searchTerm, setSearchTerm] = useState('');

    // Récupération des utilisateurs via API
    useEffect(() => {
        const fetchUsers = async () => {
            try {
                setLoading(true);
                const response = await getAllUsers();
                console.log('Données utilisateurs:', response);

                // L'API retourne {success, data, message}
                const usersData = response.data || response;
                setUsers(Array.isArray(usersData) ? usersData : []);
            } catch (error) {
                console.error("Erreur de chargement des utilisateurs", error);
                setError("Impossible de charger les utilisateurs");
            } finally {
                setLoading(false);
            }
        };

        fetchUsers();
    }, []);

    // Filtrer les utilisateurs selon la recherche
    const filteredUsers = users.filter(user => {
        const searchLower = searchTerm.toLowerCase();
        return (
            user.firstName?.toLowerCase().includes(searchLower) ||
            user.lastName?.toLowerCase().includes(searchLower) ||
            user.email?.toLowerCase().includes(searchLower) ||
            user.location?.toLowerCase().includes(searchLower)
        );
    });

    // Limiter l'affichage aux 10 premiers résultats
    const displayedUsers = filteredUsers.slice(0, 10);

    if (loading) {
        return (
            <div className="dashboard-container">
                <p>Chargement des utilisateurs...</p>
            </div>
        );
    }

    if (error) {
        return (
            <div className="dashboard-container">
                <p className="error">{error}</p>
            </div>
        );
    }

    return (
        <div className="dashboard-container">
            <aside className="dashboard-sidebar">
                <div className="sidebar-header">
                    <Link to="/dashboard">
                        <img src={logo} alt="OmaGames" className="sidebar-logo" />
                    </Link>
                </div>

                <nav className="sidebar-nav">
                    <Link to="/dashboard/users" className="nav-item active">Utilisateurs</Link>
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
                    <div className="search-bar-players">
                        <img src={recherche} alt="rechercher" className="search-icon" />
                        <input
                            type="text"
                            placeholder="Rechercher un joueur"
                            className="search-input"
                            value={searchTerm}
                            onChange={(e) => setSearchTerm(e.target.value)}
                        />
                    </div>
                </div>

                <h1 className="dashboard-user-title">Gestion des Utilisateurs</h1>
                <div className="users-stats">

                    <div className="stat-card">
                        <h3>Total Utilisateurs</h3>
                        <p className="stat-number">
                            {users.length}
                        </p>
                    </div>
                    <div className="stat-card">
                        <h3>Résultats Recherche</h3>
                        <p className="stat-number">
                            {filteredUsers.length}
                        </p>
                    </div>
                </div>
                <div className="search-bar-users">
                    <img src={recherche} alt="rechercher" className="search-icon" />
                    <input
                        type="text"
                        placeholder="Rechercher un joueur"
                        className="search-input"
                        value={searchTerm}
                        onChange={(e) => setSearchTerm(e.target.value)}
                    />
                </div>
                <div className="users-table">
                    <table>
                        <thead>
                            <tr>
                                <th>ID</th>
                                <th>Nom</th>
                                <th>Email</th>
                                <th>Localisation</th>
                                <th>Date création</th>
                            </tr>
                        </thead>
                        <tbody>
                            {displayedUsers.length === 0 ? (
                                <tr>
                                    <td colSpan="5">
                                        Aucun utilisateur trouvé
                                    </td>
                                </tr>
                            ) : (
                                displayedUsers.map(user => (
                                    <tr key={user.userId}>
                                        <td>
                                            {user.userId?.substring(0, 8)}...
                                        </td>
                                        <td>
                                            {user.firstName} {user.lastName}
                                        </td>
                                        <td>
                                            {user.email}
                                        </td>
                                        <td>
                                            {user.location || 'Non renseignée'}
                                        </td>
                                        <td>
                                            {new Date(user.creationDate).toLocaleDateString('fr-FR')}
                                        </td>
                                    </tr>
                                ))
                            )}
                        </tbody>
                    </table>
                </div>
            </main>
        </div>
    );
}
