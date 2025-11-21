import React, { useState, useEffect } from 'react';
import SearchBar from './SearchBar';
import StatsCards from './StatsCards';
import UsersTable from './UsersTable';
import UserModal from './UserModal';
import { getAllUsers } from '../services/api';

export default function UsersManagement() {
    const [users, setUsers] = useState([]);
    const [loading, setLoading] = useState(true);
    const [error, setError] = useState(null);
    const [searchTerm, setSearchTerm] = useState('');
    const [selectedUser, setSelectedUser] = useState(null);
    const [showModal, setShowModal] = useState(false);

    // Récupération des utilisateurs via API
    useEffect(() => {
        const fetchUsers = async () => {
            try {
                setLoading(true);
                const response = await getAllUsers();
                console.log('Réponse complète API:', response);
                
                // L'API retourne {success, data, message}
                const usersData = response.data || response;
                console.log('usersData final:', usersData);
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

    // Ouvrir la modal avec les détails de l'utilisateur
    const handleUserClick = (user) => {
        setSelectedUser(user);
        setShowModal(true);
    };

    // Fermer la modal
    const closeModal = () => {
        setShowModal(false);
        setSelectedUser(null);
    };

    // Mettre à jour l'utilisateur localement après modification
    const handleUserUpdated = (updatedUser) => {
        setUsers(users.map(u => 
            u.userId === updatedUser.userId ? updatedUser : u
        ));
        // Mettre à jour aussi l'utilisateur sélectionné si la modal reste ouverte
        if (selectedUser?.userId === updatedUser.userId) {
            setSelectedUser(updatedUser);
        }
    };

    // Supprimer l'utilisateur de la liste
    const handleUserDeleted = (userId) => {
        setUsers(users.filter(u => u.userId !== userId));
    };

    // Statistiques pour les cartes
    const stats = [
        { title: "Total Utilisateurs", value: users.length },
        { title: "Résultats Recherche", value: filteredUsers.length }
    ];

    if (loading) {
        return <p>Chargement des utilisateurs...</p>;
    }

    if (error) {
        return <p className="error">{error}</p>;
    }

    return (
        <>
            <div className="dashboard-header">
                <h1 className="dashboard-user-title">Gestion des Utilisateurs</h1>
            </div>
            
            <StatsCards stats={stats} />
            <div className="sidebar-user">
                <SearchBar 
                        value={searchTerm}
                        onChange={setSearchTerm}
                        placeholder="Rechercher un utilisateur"
                />
            </div>
            <UsersTable 
                users={displayedUsers}
                onUserClick={handleUserClick}
            />
            

            {showModal && (
                <UserModal 
                    user={selectedUser}
                    onClose={closeModal}
                    onUserUpdated={handleUserUpdated}
                    onUserDeleted={handleUserDeleted}
                />
            )}
        </>
    );
}
