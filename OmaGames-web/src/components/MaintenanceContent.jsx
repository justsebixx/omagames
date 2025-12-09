import { useState, useEffect } from 'react';
import { maintenanceService } from '../services/api';
import '../styles/Maintenance.css';

export default function MaintenanceContent() {
    const [systemStatus, setSystemStatus] = useState(null);
    const [loading, setLoading] = useState(true);
    const [error, setError] = useState(null);
    const [autoRefresh, setAutoRefresh] = useState(true);

    const fetchSystemStatus = async () => {
        try {
            const data = await maintenanceService.getSystemStatus();
            setSystemStatus(data);
            setError(null);
        } catch (err) {
            setError('Erreur lors de la récupération des données de maintenance');
            console.error(err);
        } finally {
            setLoading(false);
        }
    };

    useEffect(() => {
        fetchSystemStatus();
    }, []);

    useEffect(() => {
        if (!autoRefresh) return;

        const interval = setInterval(() => {
            fetchSystemStatus();
        }, 30000); // Rafraîchir toutes les 30 secondes

        return () => clearInterval(interval);
    }, [autoRefresh]);

    const getStatusColor = (status) => {
        switch (status) {
            case 'up':
                return 'status-healthy';
            case 'slow':
                return 'status-warning';
            case 'error':
                return 'status-error';
            default:
                return 'status-unknown';
        }
    };

    const getStatusIcon = (status) => {
        switch (status) {
            case 'healthy':
                return 'OK';
            case 'up':
                return '✓';
            case 'degraded':
            case 'slow':
                return 'Lent';
            case 'down':
            case 'error':
                return 'Panne';
            default:
                return '?';
        }
    };

    const formatUptime = (seconds) => {
        if (!seconds) return 'N/A';
        const days = Math.floor(seconds / 86400);
        const hours = Math.floor((seconds % 86400) / 3600);
        const minutes = Math.floor((seconds % 3600) / 60);
        return `${days}j ${hours}h ${minutes}m`;
    };

    const formatBytes = (bytes) => {
        if (!bytes) return 'N/A';
        const sizes = ['B', 'KB', 'MB', 'GB', 'TB'];
        if (bytes === 0) return '0 B';
        const i = Math.floor(Math.log(bytes) / Math.log(1024));
        return Math.round((bytes / Math.pow(1024, i)) * 100) / 100 + ' ' + sizes[i];
    };

    const formatNumber = (num) => {
        if (num === null || num === undefined) return 'N/A';
        return num.toLocaleString('fr-FR');
    };

    if (loading) {
        return (
            <div className="dashboard-content">
                <div className="maintenance-loading">
                    <div className="spinner"></div>
                    <p>Chargement des données de maintenance...</p>
                </div>
            </div>
        );
    }

    if (error) {
        return (
            <div className="dashboard-content">
                <div className="maintenance-error">
                    <p>{error}</p>
                    <button onClick={fetchSystemStatus} className="btn-retry">
                        Réessayer
                    </button>
                </div>
            </div>
        );
    }

    return (
        <div className="dashboard-content">
            <div className="dashboard-header">
                <h1 className="dashboard-user-title">Maintenance Système</h1>
            </div>

            {/* État Global du Système */}
            <div className="maintenance-overview">
                <div className={`system-status-badge ${getStatusColor(systemStatus?.overall?.status)}`}>
                    <span className="status-icon">{getStatusIcon(systemStatus?.overall?.status)}</span>
                    <div>
                        <div className="status-label">État du Système</div>
                        <div className="status-value">{systemStatus?.overall?.status?.toUpperCase() || 'UNKNOWN'}</div>
                    </div>
                </div>
                <div className="overview-stat">
                    <div className="stat-label">Dernière mise à jour</div>
                    <div className="stat-value">
                        {systemStatus?.overall?.timestamp
                            ? new Date(systemStatus.overall.timestamp).toLocaleTimeString('fr-FR')
                            : 'N/A'
                        }
                    </div>
                </div>
            </div>

            {/* État des Composants */}
            <section className="maintenance-section">
                <h2 className="section-title">État des Composants</h2>
                <div className="components-grid">
                    {/* API Node.js */}
                    <div className="component-card">
                        <div className="component-header">
                            <h3>API Node.js</h3>
                            <span className={`component-status ${getStatusColor(systemStatus?.components?.api?.status)}`}>
                                {getStatusIcon(systemStatus?.components?.api?.status)} {systemStatus?.components?.api?.status}
                            </span>
                        </div>
                        <div className="component-details">
                            <div className="detail-row">
                                <span>Uptime:</span>
                                <span>{formatUptime(systemStatus?.components?.api?.uptime)}</span>
                            </div>
                            <div className="detail-row">
                                <span>Version:</span>
                                <span>{systemStatus?.components?.api?.version || 'N/A'}</span>
                            </div>
                            <div className="detail-row">
                                <span>Temps de réponse:</span>
                                <span>{systemStatus?.components?.api?.responseTime || 'N/A'} ms</span>
                            </div>
                        </div>
                    </div>

                    {/* Redis */}
                    <div className="component-card">
                        <div className="component-header">
                            <h3>Redis Cache</h3>
                            <span className={`component-status ${getStatusColor(systemStatus?.components?.redis?.status)}`}>
                                {getStatusIcon(systemStatus?.components?.redis?.status)} {systemStatus?.components?.redis?.status}
                            </span>
                        </div>
                        <div className="component-details">
                            <div className="detail-row">
                                <span>Uptime:</span>
                                <span>{formatUptime(systemStatus?.components?.redis?.uptime)}</span>
                            </div>
                            <div className="detail-row">
                                <span>Mémoire utilisée:</span>
                                <span>{formatBytes(systemStatus?.components?.redis?.memoryUsed)}</span>
                            </div>
                            <div className="detail-row">
                                <span>Connexions actives:</span>
                                <span>{formatNumber(systemStatus?.components?.redis?.connections)}</span>
                            </div>
                            <div className="detail-row">
                                <span>Clés stockées:</span>
                                <span>{formatNumber(systemStatus?.components?.redis?.keys)}</span>
                            </div>
                        </div>
                    </div>

                    {/* PostgreSQL */}
                    <div className="component-card">
                        <div className="component-header">
                            <h3>PostgreSQL</h3>
                            <span className={`component-status ${getStatusColor(systemStatus?.components?.postgresql?.status)}`}>
                                {getStatusIcon(systemStatus?.components?.postgresql?.status)} {systemStatus?.components?.postgresql?.status}
                            </span>
                        </div>
                        <div className="component-details">
                            <div className="detail-row">
                                <span>Uptime:</span>
                                <span>{formatUptime(systemStatus?.components?.postgresql?.uptime)}</span>
                            </div>
                            <div className="detail-row">
                                <span>Version:</span>
                                <span>{systemStatus?.components?.postgresql?.version || 'N/A'}</span>
                            </div>
                            <div className="detail-row">
                                <span>Connexions actives:</span>
                                <span>{formatNumber(systemStatus?.components?.postgresql?.activeConnections)}</span>
                            </div>
                            <div className="detail-row">
                                <span>Taille DB:</span>
                                <span>{formatBytes(systemStatus?.components?.postgresql?.databaseSize)}</span>
                            </div>
                        </div>
                    </div>

                    {/* Spring Boot */}
                    <div className="component-card">
                        <div className="component-header">
                            <h3>Spring Boot API</h3>
                            <span className={`component-status ${getStatusColor(systemStatus?.components?.springboot?.status)}`}>
                                {getStatusIcon(systemStatus?.components?.springboot?.status)} {systemStatus?.components?.springboot?.status}
                            </span>
                        </div>
                        <div className="component-details">
                            <div className="detail-row">
                                <span>Uptime:</span>
                                <span>{formatUptime(systemStatus?.components?.springboot?.uptime)}</span>
                            </div>
                            <div className="detail-row">
                                <span>Version:</span>
                                <span>{systemStatus?.components?.springboot?.version || 'N/A'}</span>
                            </div>
                            <div className="detail-row">
                                <span>Threads actifs:</span>
                                <span>{formatNumber(systemStatus?.components?.springboot?.activeThreads)}</span>
                            </div>
                            <div className="detail-row">
                                <span>Mémoire JVM:</span>
                                <span>{formatBytes(systemStatus?.components?.springboot?.memoryUsed)}</span>
                            </div>
                        </div>
                    </div>
                </div>
            </section>

            {/* Métriques des Requêtes */}
            <section className="maintenance-section">
                <h2 className="section-title">Métriques des Requêtes</h2>
                <div className="metrics-grid">
                    <div className="metric-card">
                        <div className="metric-content">
                            <div className="metric-label">Requêtes totales</div>
                            <div className="metric-value">{formatNumber(systemStatus?.metrics?.requests?.total)}</div>
                            <div className="metric-subtitle">Depuis le dernier redémarrage</div>
                        </div>
                    </div>

                    <div className="metric-card">
                        <div className="metric-content">
                            <div className="metric-label">Requêtes/min</div>
                            <div className="metric-value">{formatNumber(systemStatus?.metrics?.requests?.perMinute)}</div>
                            <div className="metric-subtitle">Moyenne sur 5 minutes</div>
                        </div>
                    </div>

                    <div className="metric-card">
                        <div className="metric-content">
                            <div className="metric-label">Taux de succès</div>
                            <div className="metric-value">{systemStatus?.metrics?.requests?.successRate || 0}%</div>
                            <div className="metric-subtitle">Requêtes 2xx</div>
                        </div>
                    </div>

                    <div className="metric-card">
                        <div className="metric-content">
                            <div className="metric-label">Temps moyen</div>
                            <div className="metric-value">{systemStatus?.metrics?.requests?.avgResponseTime || 0} ms</div>
                            <div className="metric-subtitle">Temps de réponse</div>
                        </div>
                    </div>

                    <div className="metric-card">
                        <div className="metric-content">
                            <div className="metric-label">Erreurs 4xx</div>
                            <div className="metric-value">{formatNumber(systemStatus?.metrics?.requests?.errors4xx)}</div>
                            <div className="metric-subtitle">Erreurs client</div>
                        </div>
                    </div>

                    <div className="metric-card">
                        <div className="metric-content">
                            <div className="metric-label">Erreurs 5xx</div>
                            <div className="metric-value">{formatNumber(systemStatus?.metrics?.requests?.errors5xx)}</div>
                            <div className="metric-subtitle">Erreurs serveur</div>
                        </div>
                    </div>
                </div>
            </section>

            {/* Performance & Ressources */}
            <section className="maintenance-section">
                <h2 className="section-title">Performance & Ressources</h2>
                <div className="performance-grid">
                    <div className="performance-card">
                        <h3>CPU & Mémoire</h3>
                        <div className="performance-details">
                            <div className="performance-bar">
                                <div className="bar-label">
                                    <span>CPU Usage</span>
                                    <span>{systemStatus?.performance?.cpu?.usage || 0}%</span>
                                </div>
                                <div className="bar-container">
                                    <div
                                        className="bar-fill"
                                        style={{
                                            width: `${systemStatus?.performance?.cpu?.usage || 0}%`,
                                            backgroundColor: systemStatus?.performance?.cpu?.usage > 80 ? '#e74c3c' : systemStatus?.performance?.cpu?.usage > 60 ? '#f39c12' : '#27ae60'
                                        }}
                                    ></div>
                                </div>
                            </div>
                            <div className="performance-bar">
                                <div className="bar-label">
                                    <span>Mémoire</span>
                                    <span>{systemStatus?.performance?.memory?.usagePercent || 0}%</span>
                                </div>
                                <div className="bar-container">
                                    <div
                                        className="bar-fill"
                                        style={{
                                            width: `${systemStatus?.performance?.memory?.usagePercent || 0}%`,
                                            backgroundColor: systemStatus?.performance?.memory?.usagePercent > 80 ? '#e74c3c' : systemStatus?.performance?.memory?.usagePercent > 60 ? '#f39c12' : '#27ae60'
                                        }}
                                    ></div>
                                </div>
                                <div className="bar-info">
                                    {formatBytes(systemStatus?.performance?.memory?.used)} / {formatBytes(systemStatus?.performance?.memory?.total)}
                                </div>
                            </div>
                        </div>
                    </div>

                    <div className="performance-card">
                        <h3>Cache Redis</h3>
                        <div className="performance-details">
                            <div className="detail-row">
                                <span>Hit Rate:</span>
                                <span className="highlight-value">{systemStatus?.performance?.redis?.hitRate || 0}%</span>
                            </div>
                            <div className="detail-row">
                                <span>Cache Hits:</span>
                                <span>{formatNumber(systemStatus?.performance?.redis?.hits)}</span>
                            </div>
                            <div className="detail-row">
                                <span>Cache Misses:</span>
                                <span>{formatNumber(systemStatus?.performance?.redis?.misses)}</span>
                            </div>
                            <div className="detail-row">
                                <span>Ops/sec:</span>
                                <span>{formatNumber(systemStatus?.performance?.redis?.opsPerSec)}</span>
                            </div>
                        </div>
                    </div>

                    <div className="performance-card">
                        <h3>Base de données</h3>
                        <div className="performance-details">
                            <div className="detail-row">
                                <span>Requêtes actives:</span>
                                <span>{formatNumber(systemStatus?.performance?.postgresql?.activeQueries)}</span>
                            </div>
                            <div className="detail-row">
                                <span>Temps moyen requête:</span>
                                <span>{systemStatus?.performance?.postgresql?.avgQueryTime || 0} ms</span>
                            </div>
                            <div className="detail-row">
                                <span>Transactions/sec:</span>
                                <span>{formatNumber(systemStatus?.performance?.postgresql?.transactionsPerSec)}</span>
                            </div>
                            <div className="detail-row">
                                <span>Deadlocks:</span>
                                <span>{formatNumber(systemStatus?.performance?.postgresql?.deadlocks)}</span>
                            </div>
                        </div>
                    </div>
                </div>
            </section>

            {/* Alertes et Avertissements */}
            {systemStatus?.alerts && systemStatus.alerts.length > 0 && (
                <section className="maintenance-section">
                    <h2 className="section-title">Alertes & Avertissements</h2>
                    <div className="alerts-list">
                        {systemStatus.alerts.map((alert, index) => (
                            <div key={index} className={`alert-item alert-${alert.severity}`}>
                                <div className="alert-icon">
                                    {alert.severity === 'critical' ? '🔴' : alert.severity === 'warning' ? '⚠️' : 'ℹ️'}
                                </div>
                                <div className="alert-content">
                                    <div className="alert-title">{alert.title}</div>
                                    <div className="alert-message">{alert.message}</div>
                                    <div className="alert-time">
                                        {new Date(alert.timestamp).toLocaleString('fr-FR')}
                                    </div>
                                </div>
                            </div>
                        ))}
                    </div>
                </section>
            )}
        </div>
    );
}
