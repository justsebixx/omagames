import { Link } from "react-router-dom";
import logo from "../assets/Logo.png";
import téléchargement from "../assets/téléchargement.png";

export default function Header() {
    return (
        <header className="site-header">
            <nav className="header-links">
                <Link to="/"><img className="logo" src={logo} alt="OmaGames" /></Link>
                <Link to="/shop" className="lien">Boutique</Link>
                <Link to="/about" className="lien">À propos</Link>
                
                <div className="download" role="button">
                    <img className="icon-download" src={téléchargement} alt=" " />
                    <span>Télécharger</span>
                </div>
            </nav>
            <div className="separator"></div>
        </header>
    );
}
