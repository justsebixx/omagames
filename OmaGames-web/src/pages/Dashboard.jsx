import { useEffect } from 'react';
import { useLocation } from 'react-router-dom';
import AdminSidebar from '../components/AdminSidebar';
import DashboardHome from '../components/DashboardHome';
import UsersManagement from '../components/UsersManagement';
import PlayerContent from '../components/PlayerContent';
import RankingContent from '../components/RankingContent';
import MaintenanceContent from '../components/MaintenanceContent';

export default function Dashboard() {
    const location = useLocation();

    // Supprimer le token quand on quitte le dashboard (déconnexion automatique)
    useEffect(() => {
        return () => {
            // Ce code s'exécute quand le composant est démonté (on quitte le dashboard)
            // Vérifier si on navigue vers une page hors dashboard
            if (!window.location.pathname.startsWith('/dashboard')) {
                localStorage.removeItem('token');
                localStorage.removeItem('user');
            }
        };
    }, []);

    // Déterminer quelle section afficher selon l'URL
    const getActiveSection = () => {
        if (location.pathname === '/dashboard/users') return 'users';
        if (location.pathname === '/dashboard/games') return 'games';
        if (location.pathname === '/dashboard/maintenance') return 'maintenance';
        if (location.pathname === '/dashboard/ranking') return 'ranking';
        if (location.pathname.startsWith('/dashboard/player/')) return 'player';
        return 'home';
    };

    const activeSection = getActiveSection();

    // Rendu du contenu selon la section active
    const renderContent = () => {
        switch (activeSection) {
            case 'users':
                return <UsersManagement />;
            case 'player':
                return <PlayerContent />;
            case 'games':
                return <div className="dashboard-content"><h1>Jeux / Parties</h1><p>À venir...</p></div>;
            case 'maintenance':
                return <MaintenanceContent />;
            case 'ranking':
                return <RankingContent />;
            default:
                return <DashboardHome />;
        }
    };

    return (
        <div className="dashboard-container">
            <AdminSidebar activeItem={activeSection} />
            <main className="dashboard-main">
                {renderContent()}
            </main>
        </div>
    );
}
