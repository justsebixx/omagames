import { useLocation } from "react-router-dom";
import Header from "./Header";
import Footer from "./Footer";

export default function Layout({ children }) {
    const location = useLocation();
    const isHomePage = location.pathname === "/";
    
    return (
        <div className={`app-shell ${isHomePage ? 'home-page' : ''}`}>
            <Header />
            <main className="site-main">{children}</main>
            <Footer />
        </div>
    );
}
