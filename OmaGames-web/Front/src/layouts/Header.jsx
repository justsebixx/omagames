import { Link } from "react-router-dom";

export default function Header() {
    return (
        <header>
            <h1>Mon site React</h1>
            <nav>
                <Link to="/">Accueil</Link> |{" "}
                <Link to="/about">À propos</Link> |{" "}
                <Link to="/contact">Contact</Link>
            </nav>
        </header>
    );
}
