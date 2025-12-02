import { useState, useEffect } from 'react';
import { getLeaderboard } from '../services/api';
import { Link } from 'react-router-dom';

// Constante des jeux en dehors du composant pour éviter les re-créations
const GAMES = [
    { id: 'snake', label: 'Snake', icon: '🐍', gameId: '1' },
    { id: 'platformer3d', label: 'PlatFormer3D', icon: '🎮', gameId: '2' },
    { id: 'playasatransformers', label: 'PlayAsATransformers', icon: '🤖', gameId: '3' }
];

export default function RankingContent() {
    const [selectedGame, setSelectedGame] = useState('snake');
    const [rankings, setRankings] = useState([]);
    const [loading, setLoading] = useState(false);
    const [error, setError] = useState(null);
    const [sortBy, setSortBy] = useState('wins'); // Critère de tri par défaut

    // Charger le classement quand le jeu sélectionné change
    useEffect(() => {
        loadRankings();
    }, [selectedGame]);

    const loadRankings = async () => {
        setLoading(true);
        setError(null);
        try {
            // Trouver le gameId correspondant au jeu sélectionné
            const game = GAMES.find(g => g.id === selectedGame);
            const gameId = game ? game.gameId : '1';
            
            console.log('Chargement du classement pour:', selectedGame, 'gameId:', gameId);
            const leaderboard = await getLeaderboard(gameId);
            console.log('Classement reçu:', leaderboard);
            
            // Les données sont déjà enrichies avec les infos du joueur
            const formattedRankings = leaderboard.slice(0, 100).map((stat, index) => {
                // Debug: voir la structure complète du player
                if (index === 0) {
                    console.log('📊 Premier stat complet:', stat);
                    console.log('🎮 Premier joueur pour debug:', stat.player);
                    console.log('🔑 Toutes les clés du player:', Object.keys(stat.player || {}));
                    console.log('👤 userId trouvé:', stat.player?.user_id);
                    console.log('🎯 player_id trouvé:', stat.player?.player_id);
                }
                
                const userId = stat.player?.user_id || stat.player?.player_id || null;
                
                return {
                    rank: index + 1,
                    playerId: stat.pgs_player_id,
                    userId: userId,
                    username: stat.player?.p_username || 'Joueur inconnu',
                    usertag: stat.player?.p_usertag || '',
                    gamesPlayed: stat.pgs_gameplayed,
                    wins: stat.pgs_win,
                    losses: stat.pgs_lose,
                    winRate: stat.pgs_gameplayed > 0 
                        ? ((stat.pgs_win / stat.pgs_gameplayed) * 100).toFixed(1)
                        : 0,
                    timePlayed: stat.pgs_timeplayed_seconds
                };
            });
            
            setRankings(formattedRankings);
        } catch (err) {
            console.error('Erreur chargement classement:', err);
            setError('Impossible de charger le classement');
        } finally {
            setLoading(false);
        }
    };

    // Trier les rankings en fonction du critère sélectionné
    const sortedRankings = [...rankings].sort((a, b) => {
        switch (sortBy) {
            case 'wins':
                return b.wins - a.wins || b.gamesPlayed - a.gamesPlayed;
            case 'losses':
                return b.losses - a.losses || b.gamesPlayed - a.gamesPlayed;
            case 'winRate':
                return parseFloat(b.winRate) - parseFloat(a.winRate) || b.wins - a.wins;
            case 'gamesPlayed':
                return b.gamesPlayed - a.gamesPlayed || b.wins - a.wins;
            case 'timePlayed':
                return b.timePlayed - a.timePlayed || b.wins - a.wins;
            default:
                return b.wins - a.wins;
        }
    }).map((player, index) => ({
        ...player,
        rank: index + 1 // Recalculer le rang après tri
    }));

    const formatTime = (seconds) => {
        if (!seconds) return "0h 0m";
        const h = Math.floor(seconds / 3600);
        const m = Math.floor((seconds % 3600) / 60);
        return `${h}h ${m}m`;
    };

    const getRankMedal = (rank) => {
        if (rank === 1) return '🥇';
        if (rank === 2) return '🥈';
        if (rank === 3) return '🥉';
        return `#${rank}`;
    };

    const getRankClass = (rank) => {
        if (rank === 1) return 'rank-gold';
        if (rank === 2) return 'rank-silver';
        if (rank === 3) return 'rank-bronze';
        return '';
    };

    const handleSort = (column) => {
        setSortBy(column);
    };

    return (
        <div className="dashboard-content">
            <div className="content-wrapper">
                <header className="content-header">
                    <div>
                        <h1>Classement mondial</h1>
                        <p>Top 100 des meilleurs joueurs par jeu</p>
                    </div>
                </header>

                {/* Sélecteur de jeu */}
                <div className="game-selector">
                    {GAMES.map(game => (
                        <button
                            key={game.id}
                            onClick={() => setSelectedGame(game.id)}
                            className={`game-button ${selectedGame === game.id ? 'active' : ''}`}
                        >
                            <span className="game-icon">{game.icon}</span>
                            <span>{game.label}</span>
                        </button>
                    ))}
                </div>

                {/* Contenu */}
                {loading && (
                    <div className="content-placeholder">
                        <div className="placeholder-center">
                            <p className="loading-message">Chargement du classement...</p>
                        </div>
                    </div>
                )}

                {error && !loading && (
                    <div className="content-placeholder">
                        <div className="placeholder-center">
                            <p className="error-message">{error}</p>
                        </div>
                    </div>
                )}

                {!loading && !error && rankings.length === 0 && (
                    <div className="content-placeholder">
                        <div className="placeholder-center">
                            <p className="placeholder-text">Aucun joueur dans ce classement</p>
                        </div>
                    </div>
                )}

                {!loading && !error && rankings.length > 0 && (
                    <div className="ranking-table-container">
                        <table className="ranking-table">
                            <thead>
                                <tr>
                                    <th>Rang</th>
                                    <th>Joueur</th>
                                    <th 
                                        className={`sortable ${sortBy === 'gamesPlayed' ? 'active' : ''}`}
                                        onClick={() => handleSort('gamesPlayed')}
                                        style={{ cursor: 'pointer' }}
                                    >
                                        Parties {sortBy === 'gamesPlayed'}
                                    </th>
                                    <th 
                                        className={`sortable ${sortBy === 'wins' ? 'active' : ''}`}
                                        onClick={() => handleSort('wins')}
                                        style={{ cursor: 'pointer' }}
                                    >
                                        Victoires {sortBy === 'wins'}
                                    </th>
                                    <th 
                                        className={`sortable ${sortBy === 'losses' ? 'active' : ''}`}
                                        onClick={() => handleSort('losses')}
                                        style={{ cursor: 'pointer' }}
                                    >
                                        Défaites {sortBy === 'losses'}
                                    </th>
                                    <th 
                                        className={`sortable ${sortBy === 'winRate' ? 'active' : ''}`}
                                        onClick={() => handleSort('winRate')}
                                        style={{ cursor: 'pointer' }}
                                    >
                                        Win Rate {sortBy === 'winRate'}
                                    </th>
                                    <th 
                                        className={`sortable ${sortBy === 'timePlayed' ? 'active' : ''}`}
                                        onClick={() => handleSort('timePlayed')}
                                        style={{ cursor: 'pointer' }}
                                    >
                                        Temps de jeu {sortBy === 'timePlayed'}
                                    </th>
                                    <th>Actions</th>
                                </tr>
                            </thead>
                            <tbody>
                                {sortedRankings.map((player) => (
                                    <tr key={player.playerId} className={getRankClass(player.rank)}>
                                        <td className="rank-cell">
                                            <span className="rank-badge">{getRankMedal(player.rank)}</span>
                                        </td>
                                        <td className="player-cell">
                                            <div className="player-info">
                                                <div className="player-avatar-small">
                                                    {player.username.charAt(0).toUpperCase()}
                                                </div>
                                                <div>
                                                    <div className="player-name">{player.username}</div>
                                                    <div className="player-tag">{player.usertag}</div>
                                                </div>
                                            </div>
                                        </td>
                                        <td>{player.gamesPlayed}</td>
                                        <td className="wins-cell">{player.wins}</td>
                                        <td className="losses-cell">{player.losses}</td>
                                        <td>
                                            <div className="winrate-cell">
                                                <span className="winrate-text">{player.winRate}%</span>
                                            </div>
                                        </td>
                                        <td>{formatTime(player.timePlayed)}</td>
                                        <td>
                                            {player.userId ? (
                                                <Link 
                                                    to={`/dashboard/player/${player.userId}`}
                                                    className="player-link"
                                                >
                                                    Voir le profil joueur →
                                                </Link>
                                            ) : (
                                                <p>Non renseigné</p>
                                            )}
                                        </td>
                                    </tr>
                                ))}
                            </tbody>
                        </table>
                    </div>
                )}

                <div className="content-actions">
                    <button className="btn-secondary">Exporter CSV</button>
                    <button className="btn-primary" onClick={loadRankings}>Actualiser</button>
                </div>
            </div>
        </div>
    );
}
