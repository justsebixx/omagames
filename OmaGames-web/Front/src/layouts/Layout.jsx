import Header from "./Header";
import Footer from "./Footer";

export default function Layout({ children }) {
    return (
        <>
            <body>
            <Header />
            <main>{children}</main>
            <Footer />
            </body>
        </>
    );
}
