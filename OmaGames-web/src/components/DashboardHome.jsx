import '../styles/DashboardHome.css';

const DashboardHome = () => {
    // Données fictives statiques pour le visuel
    const stats = {
        connectedNow: 42,
        players: {
            last24h: 187,
            lastWeek: 654,
            last30Days: 2341
        },
        newRegistrations: {
            today: 8,
            lastWeek: 56,
            last30Days: 234
        }
    };

    return (
        <div className="dashboard-home">
            <div className="dashboard-header">
                <h1>Tableau de bord</h1>
            </div>

            {/* Joueurs connectés maintenant - Ligne seule */}
            <div className="stats-row single">
                <div className="stat-card primary large">
                    <div className="stat-content">
                        <h3>Connectés maintenant</h3>
                        <p className="stat-value">{stats.connectedNow}</p>
                        <span className="stat-label">joueurs en ligne</span>
                    </div>
                </div>
            </div>

            {/* Joueurs actifs - Ligne groupée */}
            <div className="stats-section">
                <h2 className="section-title">Joueurs actifs</h2>
                <div className="stats-row">
                    <div className="stat-card success">
                        <div className="stat-content">
                            <h3>Dernières 24h</h3>
                            <p className="stat-value">{stats.players.last24h}</p>
                            <span className="stat-label">joueurs actifs</span>
                        </div>
                    </div>

                    <div className="stat-card info">
                        <div className="stat-content">
                            <h3>Dernière semaine</h3>
                            <p className="stat-value">{stats.players.lastWeek}</p>
                            <span className="stat-label">joueurs actifs</span>
                        </div>
                    </div>

                    <div className="stat-card warning">
                        <div className="stat-content">
                            <h3>30 derniers jours</h3>
                            <p className="stat-value">{stats.players.last30Days}</p>
                            <span className="stat-label">joueurs actifs</span>
                        </div>
                    </div>
                </div>
            </div>

            {/* Nouvelles inscriptions - Ligne groupée */}
            <div className="stats-section">
                <h2 className="section-title">Nouvelles inscriptions</h2>
                <div className="stats-row">
                    <div className="stat-card accent">
                        <div className="stat-content">
                            <h3>Aujourd'hui</h3>
                            <p className="stat-value">{stats.newRegistrations.today}</p>
                            <span className="stat-label">nouvelles inscriptions</span>
                        </div>
                    </div>

                    <div className="stat-card secondary">
                        <div className="stat-content">
                            <h3>Cette semaine</h3>
                            <p className="stat-value">{stats.newRegistrations.lastWeek}</p>
                            <span className="stat-label">nouveaux joueurs</span>
                        </div>
                    </div>

                    <div className="stat-card tertiary">
                        <div className="stat-content">
                            <h3>Ce mois</h3>
                            <p className="stat-value">{stats.newRegistrations.last30Days}</p>
                            <span className="stat-label">nouveaux joueurs</span>
                        </div>
                    </div>
                </div>
            </div>
        </div>
    );
};

export default DashboardHome;
