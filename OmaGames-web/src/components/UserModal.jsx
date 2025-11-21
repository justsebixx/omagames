import { Link } from 'react-router-dom';
import { useState } from 'react';
import { updateUser, deleteUser } from '../services/api';

export default function UserModal({ user, onClose, onUserUpdated, onUserDeleted }) {
    const [isEditing, setIsEditing] = useState(false);
    const [isSaving, setIsSaving] = useState(false);
    const [editedUser, setEditedUser] = useState({
        email: user?.email || '',
        phone: user?.phone || '',
        birthDate: user?.birthDate || '',
        location: user?.location || ''
    });

    if (!user) return null;

    const handleEdit = () => {
        setIsEditing(true);
    };

    const handleCancel = () => {
        setIsEditing(false);
        setEditedUser({
            email: user.email,
            phone: user.phone,
            birthDate: user.birthDate,
            location: user.location
        });
    };

    const handleSave = async () => {
        try {
            setIsSaving(true);
            const response = await updateUser(user.userId, editedUser);
            console.log('Utilisateur modifié avec succès:', response);
            
            // Créer l'utilisateur mis à jour pour mettre à jour l'état local
            const updatedUserData = {
                ...user,
                email: editedUser.email,
                phone: editedUser.phone,
                birthDate: editedUser.birthDate,
                location: editedUser.location
            };
            
            setIsEditing(false);
            
            // Notifier le parent avec les nouvelles données
            if (onUserUpdated) {
                onUserUpdated(updatedUserData);
            }
            
            alert('Utilisateur modifié avec succès !');
            onClose(); // Fermer la modal après la sauvegarde
        } catch (error) {
            console.error('Erreur lors de la modification:', error);
            alert('Erreur lors de la modification de l\'utilisateur');
        } finally {
            setIsSaving(false);
        }
    };

    const handleDelete = async () => {
        if (window.confirm(`Êtes-vous sûr de vouloir supprimer l'utilisateur ${user.firstName} ${user.lastName} ?`)) {
            try {
                await deleteUser(user.userId);
                console.log('Utilisateur supprimé avec succès');
                // Notifier le parent que l'utilisateur a été supprimé
                if (onUserDeleted) {
                    onUserDeleted(user.userId);
                }
                alert('Utilisateur supprimé avec succès !');
                onClose();
            } catch (error) {
                console.error('Erreur lors de la suppression:', error);
                alert('Erreur lors de la suppression de l\'utilisateur');
            }
        }
    };

    const handleChange = (field, value) => {
        setEditedUser(prev => ({
            ...prev,
            [field]: value
        }));
    };

    return (
        <div className="modal-overlay" onClick={onClose}>
            <div className="user-card-modal" onClick={(e) => e.stopPropagation()}>
                <button className="modal-close" onClick={onClose}>✕</button>
                
                <div className="user-card-header">
                    <div className="user-name-status">
                        <h2>{user.firstName} {user.lastName}</h2>
                        <span className={`user-status ${user.isVerified ? 'verified' : 'not-verified'}`}>
                            {user.isVerified ? '✓ Vérifié' : '⚠ Non vérifié'}
                        </span>
                    </div>
                </div>

                <div className="user-card-body">
                    {/* Informations non modifiables */}
                    <div className="user-info-section">
                        <h3 className="section-title">Informations du compte</h3>
                        
                        <div className="user-info-group">
                            <label>ID Utilisateur</label>
                            <p className="user-id">{user.userId}</p>
                        </div>

                        <div className="user-info-group">
                            <label>Date de création</label>
                            <p>{new Date(user.creationDate).toLocaleDateString('fr-FR')}</p>
                        </div>

                        <div className="user-info-group">
                            <label>Dernière modification</label>
                            <p>{new Date(user.modificationDate).toLocaleDateString('fr-FR')}</p>
                        </div>

                        <div className="user-info-group">
                            <label>Compte Joueur</label>
                            {user.userId ? (
                                <Link 
                                    to={`/dashboard/player/${user.userId}`}
                                    className="player-link"
                                >
                                    Voir le profil joueur →
                                </Link>
                            ) : (
                                <p>Non renseigné</p>
                            )}
                        </div>
                    </div>

                    {/* Informations modifiables */}
                    <div className="user-info-section editable-section">
                        <h3 className="section-title">Informations personnelles</h3>
                        
                        <div className="user-info-group">
                            <label>Email</label>
                            {isEditing ? (
                                <input
                                    type="email"
                                    className="edit-input"
                                    value={editedUser.email}
                                    onChange={(e) => handleChange('email', e.target.value)}
                                />
                            ) : (
                                <p>{user.email}</p>
                            )}
                        </div>

                        <div className="user-info-group">
                            <label>Téléphone</label>
                            {isEditing ? (
                                <input
                                    type="tel"
                                    className="edit-input"
                                    value={editedUser.phone}
                                    onChange={(e) => handleChange('phone', e.target.value)}
                                />
                            ) : (
                                <p>{user.phone || 'Non renseigné'}</p>
                            )}
                        </div>

                        <div className="user-info-group">
                            <label>Date de naissance</label>
                            {isEditing ? (
                                <input
                                    type="date"
                                    className="edit-input"
                                    value={editedUser.birthDate?.split('T')[0] || ''}
                                    onChange={(e) => handleChange('birthDate', e.target.value)}
                                />
                            ) : (
                                <p>{new Date(user.birthDate).toLocaleDateString('fr-FR')}</p>
                            )}
                        </div>

                        <div className="user-info-group">
                            <label>Localisation</label>
                            {isEditing ? (
                                <select
                                    className="edit-input"
                                    value={editedUser.location}
                                    onChange={(e) => handleChange('location', e.target.value)}
                                >
                                    <option value="">Sélectionner une région</option>
                                    <option value="EU">EU - Europe</option>
                                    <option value="AF">AF - Afrique</option>
                                    <option value="AS">AS - Asie</option>
                                    <option value="SA">SA - Amérique du Sud</option>
                                    <option value="OC">OC - Océanie</option>
                                    <option value="NA">NA - Amérique du Nord</option>
                                </select>
                            ) : (
                                <p>{user.location || 'Non renseignée'}</p>
                            )}
                        </div>
                    </div>
                </div>

                {/* Boutons d'action */}
                <div className="user-card-footer">
                    {isEditing ? (
                        <>
                            <button className="btn-cancel" onClick={handleCancel} disabled={isSaving}>
                                Annuler
                            </button>
                            <button className="btn-save" onClick={handleSave} disabled={isSaving}>
                                {isSaving ? 'Enregistrement...' : 'Enregistrer'}
                            </button>
                        </>
                    ) : (
                        <>
                            <button className="btn-delete" onClick={handleDelete}>
                                Supprimer
                            </button>
                            <button className="btn-edit" onClick={handleEdit}>
                                Modifier
                            </button>
                        </>
                    )}
                </div>
            </div>
        </div>
    );
}
