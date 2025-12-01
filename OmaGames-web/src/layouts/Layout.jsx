import { useLocation } from "react-router-dom";
import Header from "./Header";
import Footer from "./Footer";
import fond from "../assets/fond.jpg";

export default function Layout({ children }) {
    const location = useLocation();
    const isHomePage = location.pathname === "/";
    
    return (
        <div className={`app-shell ${isHomePage ? 'home-page' : ''}`}>
            <Header />
            <main className="site-main" style={{ 
                backgroundImage: `url(${fond})`, 
                backgroundSize: 'cover', 
                backgroundPosition: 'center', 
                backgroundAttachment: 'fixed',
                minHeight: '100vh'
            }}>
                {children}
            </main>
            <Footer />
        </div>
    );
}
