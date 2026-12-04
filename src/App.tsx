import { Route, Routes } from "react-router-dom";
import LandingPage from "./pages/LandingPage";
import Dashboard from "./pages/Dashboard";
import Placeholder from "./pages/Placeholder";
import AuthPage from "./pages/AuthPage";
import ObservationPage from "./observation/ObservationPage";
import ComparePage from "./pages/ComparePage";

export default function App() {
  return (
    <Routes>
      <Route path="/" element={<LandingPage />} />
      <Route path="/dashboard" element={<Dashboard />} />
      <Route path="/signin" element={<AuthPage mode="login" />} />
      <Route path="/signup" element={<AuthPage mode="signup" />} />
      <Route path="/plan/new" element={<ObservationPage />} />
      <Route path="/plan/:id/edit" element={<ObservationPage />} />
      <Route path="/plan/:id/compare" element={<ComparePage />} />
      <Route path="/plans" element={<Placeholder name="PLANS" />} />
      <Route path="/history" element={<Placeholder name="HISTORY" />} />
      <Route path="/community" element={<Placeholder name="COMMUNITY" />} />
      <Route path="/darkness" element={<Placeholder name="DARKNESS" />} />
      <Route path="/trip/:tripId" element={<Placeholder name="TRIP" />} />
    </Routes>
  );
}
