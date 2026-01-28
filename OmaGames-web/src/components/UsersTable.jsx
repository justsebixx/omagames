import PropTypes from 'prop-types';

export default function UsersTable({ users, onUserClick }) {
    return (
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
                    {users.length === 0 ? (
                        <tr>
                            <td colSpan="5">
                                Aucun utilisateur trouvé
                            </td>
                        </tr>
                    ) : (
                        users.map(user => (
                            <tr
                                key={user.userId}
                                onClick={() => onUserClick(user)}
                                className="clickable"
                            >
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
    );
}

UsersTable.propTypes = {
    users: PropTypes.arrayOf(PropTypes.shape({
        userId: PropTypes.number,
        username: PropTypes.string,
        email: PropTypes.string,
        location: PropTypes.string,
        creationDate: PropTypes.string
    })).isRequired,
    onUserClick: PropTypes.func.isRequired
};
