import { useState, useEffect } from "react";
import { useParams } from "react-router-dom";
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
    const { userId } = useParams();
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
        { id: 'transformers', names: ['PlayAsATransformers', 'playasatransformers', '3'], label: 'PlayAsATransformers' }
    ];

    // Charger le joueur si un userId est fourni dans l'URL
    useEffect(() => {
        if (userId) {
            const fetchPlayer = async () => {
                try {
                    setLoading(true);
                    const userPlayerResponse = await getUserbyPlayer(userId);
                    const playerData = userPlayerResponse.data || userPlayerResponse;
                    
                    if (playerData?.p_username) {
                        setSearchQuery(playerData.p_username);
                    }
                } catch (error) {
                    console.error('Erreur lors du chargement du joueur:', error);
                } finally {
                    setLoading(false);
                }
            };
            fetchPlayer();
        }
    }, [userId]);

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
                    try {
                        const statsData = await getPlayerGameStats(playerData.player_id);
                        setStats(statsData);
                    } catch (errStats) {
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

                    const rankIndex = leaderboard.findIndex(s => 
                        String(s.pgs_player_id) === String(player.player_id)
                    );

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
            await deletePlayer(player.player_id);
            setPlayer(null); setStats([]); setSearchQuery(''); setRankings({});
            alert('Joueur supprimé.');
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
                    <div style={{ display: 'flex', gap: 8, alignItems: 'center' }}>
                        <span className="pill">En direct</span>
                    </div>
                </header>

                {/* Barre de recherche */}
                <div style={{ marginBottom: 20 }}>
                    <input
                        type="text"
                        placeholder="Rechercher un joueur (nom ou #tag)..."
                        value={searchQuery}
                        onChange={(e) => setSearchQuery(e.target.value)}
                        style={{
                            width: '100%',
                            padding: '12px 16px',
                            fontSize: '1rem',
                            borderRadius: 8,
                            border: '1px solid #ddd',
                            outline: 'none'
                        }}
                    />
                </div>

                {/* Contenu */}
                {loading && (
                    <div className="content-placeholder">
                        <div className="placeholder-center">
                            <p style={{color:'#2196F3', fontWeight:'bold', fontSize: '18px'}}>Recherche en cours...</p>
                        </div>
                    </div>
                )}

                {error && !loading && (
                    <div className="content-placeholder">
                        <div className="placeholder-center">
                            <p style={{color:'red'}}>{error}</p>
                        </div>
                    </div>
                )}

                {!player && !loading && !error && (
                    <div className="content-placeholder">
                        <div className="placeholder-center">
                            <p className="placeholder-text">🔍 Recherchez un joueur par Nom ou Tag...</p>
                        </div>
                    </div>
                )}

                {player && !loading && (
                    <div style={{ display: 'flex', flexDirection: 'column', gap: 20 }}>
                        {/* HEADER */}
                        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', flexWrap: 'wrap', gap: 20, background: '#fff', padding: 24, borderRadius: 12, boxShadow: '0 2px 8px rgba(0,0,0,0.04)' }}>
                            <div style={{ display: 'flex', gap: 16, alignItems: 'center' }}>
                                <div style={{ width: 64, height: 64, borderRadius: 12, background: '#eef6ff', display: 'flex', alignItems: 'center', justifyContent: 'center', fontSize: 28, color: '#083145', fontWeight: 800 }}>
                                    {player.p_username.charAt(0).toUpperCase()}
                                </div>
                                <div>
                                    <h2 style={{ margin: 0, color: '#0b2b45', fontSize: '1.5rem' }}>{player.p_username}</h2>
                                    <div style={{ color: '#556670', marginTop: 4 }}>{player.p_usertag}</div>
                                    <div style={{ marginTop: 6, fontSize: '0.9rem', fontWeight: 600, color: player.p_ingame ? '#4CAF50' : '#F44336' }}>
                                        {player.p_ingame ? '● En ligne' : '● Hors ligne'}
                                    </div>
                                </div>
                            </div>
                            <div className="quick-summary" style={{ display: 'flex', gap: 15 }}>
                                <SummaryItem label="Parties" value={totalStats.games} />
                                <SummaryItem label="Victoires" value={totalStats.wins} color="#4CAF50" />
                                <SummaryItem label="Défaites" value={totalStats.losses} color="#F44336" />
                                <SummaryItem label="Win Rate" value={`${globalWinRate}%`} />
                            </div>
                        </div>

                        {/* CONTENU */}
                        <div className="player-main" style={{ display: 'flex', gap: 20, flexWrap: 'wrap' }}>
                            
                            {/* Infos */}
                            <div className="player-info-card" style={{ flex: '1 1 300px', background: '#fff', padding: 24, borderRadius: 12, boxShadow: '0 2px 8px rgba(0,0,0,0.04)', height: 'fit-content' }}>
                                <h3 style={{ marginTop: 0, borderBottom: '2px solid #f0f0f0', paddingBottom: 12, marginBottom: 20 }}>👤 Informations</h3>
                                
                                {!isEditing ? (
                                    <div style={{ display: 'grid', gap: 12 }}>
                                        <InfoRow label="ID" value={player.player_id} small />
                                        <InfoRow label="Nom" value={player.p_username} />
                                        <InfoRow label="Tag" value={player.p_usertag} />
                                        <InfoRow label="Créé le" value={new Date(player.p_creationdate).toLocaleDateString()} />
                                        
                                        <div style={{ marginTop: 20, display: 'flex', gap: 10 }}>
                                            <button onClick={() => setIsEditing(true)} className="btn-secondary" style={{flex:1}}>Modifier</button>
                                            <button onClick={handleDeletePlayer} className="btn-secondary" style={{flex:1, borderColor: '#ffcccc', color: '#d32f2f'}}>Supprimer</button>
                                        </div>
                                    </div>
                                ) : (
                                    <div style={{ display: 'flex', flexDirection: 'column', gap: 15 }}>
                                        <EditInput label="Nom" value={editedPlayer.p_username} onChange={v => setEditedPlayer({...editedPlayer, p_username: v})} />
                                        <EditInput label="Tag" value={editedPlayer.p_usertag} onChange={v => setEditedPlayer({...editedPlayer, p_usertag: v})} />
                                        <select value={String(editedPlayer.p_ingame)} onChange={e => setEditedPlayer({...editedPlayer, p_ingame: e.target.value === 'true'})} className="edit-select" style={{padding:10, borderRadius:6, border:'1px solid #ddd'}}>
                                            <option value="false">Hors ligne</option>
                                            <option value="true">En ligne</option>
                                        </select>
                                        <div style={{ marginTop: 10, display: 'flex', gap: 10 }}>
                                            <button onClick={handleUpdatePlayer} className="btn-primary" style={{flex:1}}>Enregistrer</button>
                                            <button onClick={() => setIsEditing(false)} className="btn-secondary" style={{flex:1}}>Annuler</button>
                                        </div>
                                    </div>
                                )}
                            </div>

                            {/* Stats */}
                            <div className="player-stats-card" style={{ flex: '2 1 400px', background: '#fff', padding: 24, borderRadius: 12, boxShadow: '0 2px 8px rgba(0,0,0,0.04)' }}>
                                <h3 style={{ marginTop: 0, borderBottom: '2px solid #f0f0f0', paddingBottom: 12, marginBottom: 20 }}>🏆 Statistiques & Classement</h3>

                                <div style={{ display: 'flex', flexDirection: 'column', gap: 16 }}>
                                    {displayList.map((item) => {
                                        const winRate = item.played > 0 ? Math.round((item.wins / item.played) * 100) : 0;
                                        return (
                                            <div key={item.key} style={{ background: '#f9fafb', padding: 16, borderRadius: 8, border: '1px solid #eee', opacity: item.hasData ? 1 : 0.7 }}>
                                                <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 10 }}>
                                                    <strong style={{ fontSize: '1.1rem', color: '#0b2b45' }}>{item.label}</strong>
                                                    
                                                    {item.hasData ? (
                                                        <span style={{ background: item.rank ? '#fff8e1' : '#eee', color: item.rank ? '#f57f17' : '#888', padding: '4px 12px', borderRadius: 20, fontSize: '0.85rem', fontWeight: 'bold', border: item.rank ? '1px solid #ffe082' : '1px solid transparent' }}>
                                                            {item.rank ? `#${item.rank} Mondial` : 'Non Classé'}
                                                        </span>
                                                    ) : (
                                                        <span style={{ fontSize: '0.8rem', color: '#999' }}>Aucune partie jouée</span>
                                                    )}
                                                </div>

                                                {item.hasData && (
                                                    <>
                                                        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(100px, 1fr))', gap: 10, fontSize: '0.9rem' }}>
                                                            <div style={{color:'#555'}}>🎮 <strong>{item.played}</strong> Jouées</div>
                                                            <div style={{color:'#2e7d32'}}>✅ <strong>{item.wins}</strong> Victoires</div>
                                                            <div style={{color:'#c62828'}}>❌ <strong>{item.losses}</strong> Défaites</div>
                                                            <div style={{color:'#555'}}>⏱ <strong>{formatTime(item.time)}</strong> Jeu</div>
                                                        </div>
                                                        <div style={{ marginTop: 10, height: 6, background: '#e0e0e0', borderRadius: 3, overflow: 'hidden' }}>
                                                            <div style={{ width: `${winRate}%`, height: '100%', background: '#4CAF50' }}></div>
                                                        </div>
                                                    </>
                                                )}
                                            </div>
                                        );
                                    })}
                                </div>
                                
                                <div style={{ marginTop: 20, paddingTop: 15, borderTop: '1px solid #eee', textAlign: 'right', color: '#666', fontSize: '0.9rem' }}>
                                    Temps total passé en jeu : <strong>{formatTime(totalStats.time)}</strong>
                                </div>
                            </div>
                        </div>
                    </div>
                )}

                <div className="content-actions">
                    <button className="btn-secondary">Exporter CSV</button>
                    <button className="btn-primary" onClick={() => window.location.reload()}>Actualiser</button>
                </div>
            </div>
        </div>
    );
}

function SummaryItem({ label, value, color = '#333' }) {
    return (
        <div style={{ textAlign: 'center', minWidth: 70 }}>
            <div style={{ fontSize: '1.2rem', fontWeight: 700, color }}>{value}</div>
            <div style={{ fontSize: '0.75rem', color: '#888', textTransform: 'uppercase', letterSpacing: 0.5 }}>{label}</div>
        </div>
    );
}

function InfoRow({ label, value, small }) {
    return (
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
            <span style={{ color: '#666', fontSize: '0.9rem' }}>{label}</span>
            <span style={{ fontWeight: 600, color: '#333', fontSize: small ? '0.8rem' : '0.95rem', maxWidth: '60%', overflow: 'hidden', textOverflow: 'ellipsis' }}>{value}</span>
        </div>
    );
}

function EditInput({ label, value, onChange }) {
    return (
        <div style={{ display: 'flex', flexDirection: 'column', gap: 5 }}>
            <label style={{ fontSize: '0.85rem', fontWeight: 600, color: '#666' }}>{label}</label>
            <input type="text" value={value || ''} onChange={(e) => onChange(e.target.value)} style={{ padding: 10, borderRadius: 6, border: '1px solid #ddd', fontSize: '0.95rem' }} />
        </div>
    );
}
