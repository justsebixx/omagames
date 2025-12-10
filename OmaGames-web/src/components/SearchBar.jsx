import PropTypes from 'prop-types';
import recherche from "../assets/recherche.png";

export default function SearchBar({ value, onChange, placeholder = "Rechercher..." }) {
    return (
        <div className="search-bar-players">
            <img src={recherche} alt="rechercher" className="search-icon" />
            <input
                type="text"
                placeholder={placeholder}
                className="search-input"
                value={value}
                onChange={(e) => onChange(e.target.value)}
            />
        </div>
    );
}

SearchBar.propTypes = {
    value: PropTypes.string.isRequired,
    onChange: PropTypes.func.isRequired,
    placeholder: PropTypes.string
};
