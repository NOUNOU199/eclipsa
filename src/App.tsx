import { Route, Routes } from "react-router-dom";
import LandingPage from "./pages/LandingPage";
import Dashboard from "./pages/Dashboard";
import SavedPlansPage from "./pages/SavedPlansPage";
import TripLogPage from "./pages/TripLogPage";
import CommunityPage from "./pages/CommunityPage";
import ProfilePage from "./pages/ProfilePage";
import Placeholder from "./pages/Placeholder";
import AuthPage from "./pages/AuthPage";
import ObservationPage from "./observation/ObservationPage";
import ComparePage from "./pages/ComparePage";
import { MilkyWayAnnouncer } from "./components/MilkyWayCursor";

export default function App() {
  return (
    <>
      <Routes>
      <Route path="/" element={<LandingPage />} />
      <Route path="/dashboard" element={<Dashboard />} />
      <Route path="/signin" element={<AuthPage mode="login" />} />
      <Route path="/signup" element={<AuthPage mode="signup" />} />
      <Route path="/plan/new" element={<ObservationPage />} />
      <Route path="/plan/:id/edit" element={<ObservationPage />} />
      <Route path="/plan/:id/compare" element={<ComparePage />} />
      <Route path="/plans" element={<SavedPlansPage />} />
      <Route path="/history" element={<TripLogPage />} />
      <Route path="/community" element={<CommunityPage />} />
      <Route path="/profile" element={<ProfilePage />} />
      <Route path="/darkness" element={<Placeholder name="DARKNESS" />} />
      <Route path="/trip/:tripId" element={<Placeholder name="TRIP" />} />
      </Routes>
      <MilkyWayAnnouncer />
    </>
  );
}
