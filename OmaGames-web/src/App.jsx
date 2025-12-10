import { Routes, Route } from "react-router-dom";
import ScrollToTop from "./components/ScrollToTop";
import { ProtectedRoute } from "./components/ProtectedRoute";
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
        <Route path="/dashboard" element={<ProtectedRoute><Dashboard /></ProtectedRoute>} />
        <Route path="/dashboard/users" element={<ProtectedRoute><Dashboard /></ProtectedRoute>} />
        <Route path="/dashboard/games" element={<ProtectedRoute><Dashboard /></ProtectedRoute>} />
        <Route path="/dashboard/maintenance" element={<ProtectedRoute><Dashboard /></ProtectedRoute>} />
        <Route path="/dashboard/ranking" element={<ProtectedRoute><Dashboard /></ProtectedRoute>} />
        <Route path="/dashboard/player/:username" element={<ProtectedRoute><Dashboard /></ProtectedRoute>} />
        <Route path="/dashboard/player/:userId" element={<ProtectedRoute><Dashboard /></ProtectedRoute>} />
      </Routes>
    </>
  );
}

export default App;
