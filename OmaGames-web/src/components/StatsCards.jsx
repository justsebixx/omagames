import PropTypes from 'prop-types';

export default function StatsCards({ stats }) {
    return (
        <div className="users-stats">
            {stats.map((stat, index) => (
                <div className="stat-card" key={index}>
                    <h3>{stat.title}</h3>
                    <p className="stat-number">{stat.value}</p>
                </div>
            ))}
        </div>
    );
}

StatsCards.propTypes = {
    stats: PropTypes.arrayOf(PropTypes.shape({
        title: PropTypes.string.isRequired,
        value: PropTypes.oneOfType([PropTypes.string, PropTypes.number]).isRequired
    })).isRequired
};
