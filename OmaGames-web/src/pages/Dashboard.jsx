import { useLocation } from 'react-router-dom';
import DashboardSidebar from '../components/DashboardSidebar';
import DashboardContent from '../components/DashboardContent';
import UsersManagement from '../components/UsersManagement';

export default function Dashboard() {
    const location = useLocation();
    
    // Déterminer quelle section afficher selon l'URL
    const getActiveSection = () => {
        if (location.pathname === '/dashboard/users') return 'users';
        if (location.pathname === '/dashboard/games') return 'games';
        if (location.pathname === '/dashboard/maintenance') return 'maintenance';
        if (location.pathname === '/dashboard/ranking') return 'ranking';
        return 'home';
    };

    const activeSection = getActiveSection();

    // Rendu du contenu selon la section active
    const renderContent = () => {
        switch (activeSection) {
            case 'users':
                return <UsersManagement />;
            case 'games':
                return <div className="dashboard-content"><h1>Jeux / Parties</h1><p>À venir...</p></div>;
            case 'maintenance':
                return <div className="dashboard-content"><h1>Maintenance</h1><p>À venir...</p></div>;
            case 'ranking':
                return <div className="dashboard-content"><h1>Classement</h1><p>À venir...</p></div>;
            default:
                return <DashboardContent />;
        }
    };

    return (
        <div className="dashboard-container">
            <DashboardSidebar activeItem={activeSection} />
            <main className="dashboard-main">
                {renderContent()}
            </main>
        </div>
    );
}
