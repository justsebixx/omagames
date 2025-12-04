import { Routes, Route } from "react-router-dom";
import ScrollToTop from "./components/ScrollToTop";
import Layout from "./layouts/Layout";
import Home from "./pages/Home";
import About from "./pages/About";
import LearnMore from "./pages/LearnMore";
import PrivacyPolicy from "./pages/PrivacyPolicy";
import LegalNotice from "./pages/LegalNotice";
import Shop from "./pages/Shop";
import Login from "./pages/Login";
import TwoFactorVerification from "./pages/TwoFactorVerification";
import Dashboard from "./pages/Dashboard";


function App() {
  return (
    <>
      <ScrollToTop />
      <Routes>
      <Route path="/" element={<Layout><Home /></Layout>} />
      <Route path="/login" element={<Login />} />
      <Route path="/verify-2fa" element={<TwoFactorVerification />} />
      <Route path="/about" element={<Layout><About /></Layout>} />
      <Route path="/learn-more" element={<Layout><LearnMore /></Layout>} />
      <Route path="/privacy-policy" element={<Layout><PrivacyPolicy /></Layout>} />
      <Route path="/legal-notice" element={<Layout><LegalNotice /></Layout>} />
      <Route path="/shop" element={<Layout><Shop /></Layout>} />
      <Route path="/dashboard" element={<Dashboard />} />
      <Route path="/dashboard/users" element={<Dashboard />} />
      <Route path="/dashboard/games" element={<Dashboard />} />
      <Route path="/dashboard/maintenance" element={<Dashboard />} />
      <Route path="/dashboard/ranking" element={<Dashboard />} />
      <Route path="/dashboard/player/:username" element={<Dashboard />} />
      <Route path="/dashboard/player/:userId" element={<Dashboard />} />
    </Routes>
    </>
  );
}

export default App;
