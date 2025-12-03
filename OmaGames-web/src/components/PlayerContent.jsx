import { useState, useEffect } from "react";
import { useParams, useSearchParams, useNavigate, Link } from "react-router-dom";
import { 
    getUserbyPlayer,
    getPlayerByUsername, 
    getPlayerByUsertag, 
    getPlayerGameStats, 
    getLeaderboard, 
    updatePlayer, 
    deletePlayer 
} from "../services/api";

export default function PlayerContent() {
    const params = useParams();
    const [searchParams] = useSearchParams();
    const navigate = useNavigate();
    
    // Le paramètre peut être un userId (depuis UserModal) ou un username (depuis RankingContent)
    const paramValue = params.userId || params.username || params['*'];
    const usernameFromSearch = searchParams.get('username');
    
    const [searchQuery, setSearchQuery] = useState('');
    const [player, setPlayer] = useState(null);
    const [stats, setStats] = useState([]);
    const [loading, setLoading] = useState(false);
    const [error, setError] = useState(null);
    const [isEditing, setIsEditing] = useState(false);
    const [editedPlayer, setEditedPlayer] = useState(null);
    const [rankings, setRankings] = useState({});

    // Mapping des Jeux (ID Backend <-> Label Frontend)
    const GAME_LIST = [
        { id: 'snake', names: ['snake', 'Snake', '1'], label: 'Snake' },
        { id: 'platformer3d', names: ['PlatFormer3D', 'platformer3d', '2'], label: 'PlatFormer3D' },
        { id: 'playasatransformers', names: ['PlayAsATransformers', 'playasatransformers', '3'], label: 'PlayAsATransformers' }
    ];

    // Charger le joueur depuis l'URL (username ou userId)
    useEffect(() => {
        // Priorité 1: username depuis search params (ancien format)
        if (usernameFromSearch) {
            console.log('🔍 Username depuis search params:', usernameFromSearch);
            setLoading(true);
            setSearchQuery(usernameFromSearch);
            return;
        }
        
        // Priorité 2: paramètre dans le path
        if (paramValue) {
            // Vérifier si c'est un UUID (userId) ou un username
            const isUUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(paramValue);
            
            if (isUUID) {
                // C'est un userId, charger le joueur via getUserbyPlayer
                console.log('🔍 UserId détecté dans le path:', paramValue);
                const fetchPlayer = async () => {
                    try {
                        setLoading(true);
                        setError(null);
                        
                        const userPlayerResponse = await getUserbyPlayer(paramValue);
                        console.log('✅ Réponse getUserbyPlayer:', userPlayerResponse);
                        
                        const playerData = userPlayerResponse?.data || userPlayerResponse;
                        
                        if (!playerData) {
                            console.error('❌ Aucune donnée joueur');
                            setError('Joueur non trouvé');
                            return;
                        }
                        
                        if (playerData?.p_username) {
                            console.log('✅ Username trouvé:', playerData.p_username);
                            setSearchQuery(playerData.p_username);
                        } else {
                            console.error('❌ Pas de username dans playerData');
                        }
                    } catch (error) {
                        console.error('❌ Erreur lors du chargement du joueur:', error);
                        setError('Impossible de charger le joueur');
                    } finally {
                        setLoading(false);
                    }
                };
                fetchPlayer();
            } else {
                // C'est un username, l'utiliser directement
                console.log('🔍 Username détecté dans le path:', paramValue);
                setLoading(true);
                setSearchQuery(decodeURIComponent(paramValue));
            }
        }
    }, [paramValue, usernameFromSearch]);

    // Recherche (Debounce 600ms)
    useEffect(() => {
        if (!searchQuery || !searchQuery.trim()) {
            setPlayer(null);
            setStats([]);
            setError(null);
            setRankings({});
            return;
        }

        const delaySearch = setTimeout(async () => {
            setLoading(true);
            setError(null);
            setPlayer(null);
            setStats([]);
            setRankings({});

            try {
                let playerData;
                if (searchQuery.includes('#')) {
                     playerData = await getPlayerByUsertag(searchQuery);
                } else {
                     playerData = await getPlayerByUsername(searchQuery);
                }

                if (playerData) {
                    setPlayer(playerData);
                    setEditedPlayer(playerData);
                    console.log('Player chargé:', playerData);
                    try {
                        const statsData = await getPlayerGameStats(playerData.player_id);
                        console.log('Stats reçues de l\'API:', statsData);
                        setStats(statsData);
                    } catch (errStats) {
                        console.error('Erreur lors du chargement des stats:', errStats);
                        setStats([]);
                    }
                }
            } catch (err) {
                console.log("Joueur introuvable pour l'instant...");
                setError("Joueur introuvable");
            } finally {
                setLoading(false);
            }
        }, 600);

        return () => clearTimeout(delaySearch);
    }, [searchQuery]);

    // Calcul du Classement
    useEffect(() => {
        if (!player || !stats || stats.length === 0) return;

        let isMounted = true;

        const fetchRankings = async () => {
            const newRankings = {};

            await Promise.all(stats.map(async (myStat) => {
                const backendGameId = myStat.pgs_game_id;
                if (!backendGameId) return;

                const gameDef = GAME_LIST.find(g => 
                    g.names.some(n => String(n).toLowerCase() === String(backendGameId).toLowerCase())
                );

                if (gameDef) {
                    const leaderboard = await getLeaderboard(backendGameId);
                    
                    if (!isMounted) return;

                    // La nouvelle API retourne: {playerId, username, usertag, gameId, ...}
                    const rankIndex = leaderboard.findIndex(entry => {
                        const entryPlayerId = entry.playerId || entry.player_id || entry.pgs_player_id;
                        return String(entryPlayerId) === String(player.player_id);
                    });

                    if (rankIndex !== -1) {
                        newRankings[gameDef.id] = rankIndex + 1;
                    }
                }
            }));

            if (isMounted) {
                setRankings(newRankings);
            }
        };

        fetchRankings();
        return () => { isMounted = false; };
    }, [player, stats]);

    // Handlers
    const handleUpdatePlayer = async () => {
        if (!player) return;
        try {
            const payload = {
                p_username: editedPlayer.p_username,
                p_usertag: editedPlayer.p_usertag,
                p_ingame: !!editedPlayer.p_ingame
            };
            await updatePlayer(player.player_id, payload);
            const updated = { ...player, ...payload };
            setPlayer(updated);
            setEditedPlayer(updated);
            setIsEditing(false);
            alert('Joueur modifié avec succès');
        } catch (err) {
            alert("Erreur modification : " + (err.response?.data?.message || err.message));
        }
    };

    const handleDeletePlayer = async () => {
        if (!player || !window.confirm('Supprimer définitivement ce joueur ?')) return;
        try {
            await deletePlayer(player.player_id, player.user_id);
            alert('Joueur supprimé.');
            // Rediriger vers le dashboard principal
            navigate('/dashboard');
        } catch (err) {
            alert("Erreur suppression");
        }
    };

    const formatTime = (seconds) => {
        if (!seconds) return "0h 0m";
        const h = Math.floor(seconds / 3600);
        const m = Math.floor((seconds % 3600) / 60);
        return `${h}h ${m}m`;
    };

    const totalStats = (stats || []).reduce((acc, s) => ({
        games: acc.games + (s.pgs_gameplayed || 0),
        wins: acc.wins + (s.pgs_win || 0),
        losses: acc.losses + (s.pgs_lose || 0),
        time: acc.time + (s.pgs_timeplayed_seconds || 0)
    }), { games: 0, wins: 0, losses: 0, time: 0 });

    const globalWinRate = totalStats.games > 0 
        ? ((totalStats.wins / totalStats.games) * 100).toFixed(1) 
        : 0;

    const displayList = GAME_LIST.map(gameDef => {
        const stat = stats.find(s => 
            gameDef.names.some(n => String(n).toLowerCase() === String(s.pgs_game_id || '').toLowerCase())
        );

        return {
            key: gameDef.id,
            label: gameDef.label,
            hasData: !!stat,
            played: stat?.pgs_gameplayed || 0,
            wins: stat?.pgs_win || 0,
            losses: stat?.pgs_lose || 0,
            time: stat?.pgs_timeplayed_seconds || 0,
            rank: rankings[gameDef.id]
        };
    });

    return (
        <div className="dashboard-content">
            <div className="content-wrapper">
                <header className="content-header">
                    <div>
                        <h1>Tableau de bord joueurs</h1>
                    </div>
                </header>

                {/* Contenu */}
                {loading && (
                    <div className="content-placeholder">
                        <div className="placeholder-center">
                            <p className="loading-message">Recherche en cours...</p>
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

                {player && !loading && (
                    <div className="player-result-container">
                        {/* HEADER */}
                        <div className="player-header-card">
                            <div className="player-header-left">
                                <div className="player-avatar-large">
                                    {player.p_username.charAt(0).toUpperCase()}
                                </div>
                                <div className="player-header-info">
                                    <h2>{player.p_username}</h2>
                                    <div className="player-usertag">{player.p_usertag}</div>
                                    <div className={`player-status ${player.p_ingame ? 'online' : 'offline'}`}>
                                        {player.p_ingame ? '● En ligne' : '● Hors ligne'}
                                    </div>
                                </div>
                            </div>
                            <div className="quick-summary">
                                <SummaryItem label="Parties" value={totalStats.games} />
                                <SummaryItem label="Victoires" value={totalStats.wins} color="#4CAF50" />
                                <SummaryItem label="Défaites" value={totalStats.losses} color="#F44336" />
                                <SummaryItem label="Win Rate" value={`${globalWinRate}%`} />
                            </div>
                        </div>

                        {/* CONTENU */}
                        <div className="player-main">
                            
                            {/* Infos */}
                            <div className="player-info-card">
                                <h3>Informations</h3>
                                
                                {!isEditing ? (
                                    <div className="info-grid">
                                        <InfoRow label="ID" value={player.player_id} small />
                                        <InfoRow label="Nom" value={player.p_username} />
                                        <InfoRow label="Tag" value={player.p_usertag} />
                                        <InfoRow label="Créé le" value={new Date(player.p_creationdate).toLocaleDateString()} />
                                    </div>
                                ) : (
                                    <div className="edit-form">
                                        <EditInput label="Nom" value={editedPlayer.p_username} onChange={v => setEditedPlayer({...editedPlayer, p_username: v})} />
                                        <EditInput label="Tag" value={editedPlayer.p_usertag} onChange={v => setEditedPlayer({...editedPlayer, p_usertag: v})} />
                                        <select value={String(editedPlayer.p_ingame)} onChange={e => setEditedPlayer({...editedPlayer, p_ingame: e.target.value === 'true'})} className="edit-select">
                                            <option value="false">Hors ligne</option>
                                            <option value="true">En ligne</option>
                                        </select>
                                        <div className="edit-actions">
                                            <button onClick={handleUpdatePlayer} className="btn-primary">Enregistrer</button>
                                            <button onClick={() => setIsEditing(false)} className="btn-secondary">Annuler</button>
                                        </div>
                                    </div>
                                )}
                            </div>

                            {/* Stats */}
                            <div className="player-stats-card">
                                <h3>Statistiques & Classement</h3>

                                <div className="stats-list">
                                    {displayList.map((item) => {
                                        const winRate = item.played > 0 ? Math.round((item.wins / item.played) * 100) : 0;
                                        return (
                                            <div key={item.key} className={`game-stat-item ${!item.hasData ? 'no-data' : ''}`}>
                                                <div className="game-stat-header">
                                                    <strong className="game-stat-title">{item.label}</strong>
                                                    
                                                    {item.hasData ? (
                                                        item.rank ? (
                                                            <Link 
                                                                to={`/dashboard/ranking?game=${item.key}`}
                                                                className="game-rank-badge ranked"
                                                                style={{ textDecoration: 'none', cursor: 'pointer' }}
                                                            >
                                                                #{item.rank} Mondial
                                                            </Link>
                                                        ) : (
                                                            <span className="game-rank-badge unranked">Non Classé</span>
                                                        )
                                                    ) : (
                                                        <span className="game-rank-badge no-data">Aucune partie jouée</span>
                                                    )}
                                                </div>

                                                {item.hasData && (
                                                    <>
                                                        <div className="game-stats-grid">
                                                            <div className="stat-item"><strong>{item.played}</strong> Jouées</div>
                                                            <div className="stat-item wins"><strong>{item.wins}</strong> Victoires</div>
                                                            <div className="stat-item losses"><strong>{item.losses}</strong> Défaites</div>
                                                            <div className="stat-item"><strong>{formatTime(item.time)}</strong> Jeu</div>
                                                        </div>
                                                        <div className="win-rate-bar">
                                                            <div className="win-rate-fill" style={{ width: `${winRate}%` }}></div>
                                                        </div>
                                                    </>
                                                )}
                                            </div>
                                        );
                                    })}
                                </div>
                                
                                <div className="stats-total-time">
                                    Temps total passé en jeu : <strong>{formatTime(totalStats.time)}</strong>
                                </div>
                            </div>
                        </div>
                    </div>
                )}

                <div className="player-actions">
                    <button onClick={() => setIsEditing(true)} className="btn-secondary">Modifier</button>
                    <button onClick={handleDeletePlayer} className="btn-secondary delete-button">Supprimer</button>
                </div>
            </div>
        </div>
    );
}

function SummaryItem({ label, value, color = '#333' }) {
    return (
        <div className="summary-item">
            <div className="summary-value" style={{ color }}>{value}</div>
            <div className="summary-label">{label}</div>
        </div>
    );
}

function InfoRow({ label, value, small }) {
    return (
        <div className="info-row">
            <span className="info-row-label">{label}</span>
            <span className={`info-row-value ${small ? 'small' : ''}`}>{value}</span>
        </div>
    );
}

function EditInput({ label, value, onChange }) {
    return (
        <div className="edit-input-group">
            <label>{label}</label>
            <input type="text" value={value || ''} onChange={(e) => onChange(e.target.value)} />
        </div>
    );
}
