import { Link } from "react-router-dom";
import facebook from "../assets/facebook.jpg";
import twitter from "../assets/twitter.png";
import insta from "../assets/insta.png";

export default function Footer() {
    return (
        <footer className="site-footer">
            <div className="social-links">
                <Link to="/"><img className="twitter-icon" src={twitter} alt="Twitter Omagames" /></Link>
                <Link to="/"><img className="facebook-icon" src={facebook} alt="Facebook Omagames" /></Link>
                <Link to="/"><img className="insta-icon" src={insta} alt="Instagram Omagames" /></Link>
            </div>
            <nav className="footer-links">
                <Link to="/learn-more" className="lien">En savoir plus</Link>
                <Link to="/privacy-policy" className="lien">Politique de confidentialité</Link>
                <Link to="/legal-notice" className="lien">Mentions légales</Link>
                <Link to="/about" className="lien">À propos</Link>
            </nav>
            <div className="separator"></div>
            <small>OMAGAMES ® 2025 - 2025 ALL RIGHTS RESERVED</small>
        </footer>
    )
}
