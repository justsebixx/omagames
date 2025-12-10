import { useLocation } from "react-router-dom";
import PropTypes from 'prop-types';
import Header from "./Header";
import Footer from "./Footer";
import fond from "../assets/fond.jpg";

export default function Layout({ children }) {
    const location = useLocation();
    const isHomePage = location.pathname === "/";

    return (
        <div className={`app-shell ${isHomePage ? 'home-page' : ''}`}>
            <Header />
            <main className="site-main" style={{ backgroundImage: `url(${fond})` }}>
                {children}
            </main>
            <Footer />
        </div>
    );
}

Layout.propTypes = {
    children: PropTypes.node.isRequired
};
