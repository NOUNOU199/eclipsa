import { Route, Routes } from "react-router-dom";
import LandingPage from "./pages/LandingPage";
import Dashboard from "./pages/Dashboard";
import SavedPlansPage from "./pages/SavedPlansPage";
import TripLogPage from "./pages/TripLogPage";
import CommunityPage from "./pages/CommunityPage";
import ProfilePage from "./pages/ProfilePage";
import { AuthCallback, Recover, Conditions, Notifications, TripPage, Community, Profile } from "./integration/Workspace";
import { Navigate, Outlet, useNavigate } from "react-router-dom";
import { useEffect } from "react";
import { currentSession } from "./services/api";
import "./integration/workspace.css";
function Member() {
  const navigate = useNavigate();
  useEffect(() => {
    const exit = () => navigate("/signin", {replace:true});
    window.addEventListener("astrogaze:auth-expired",exit);
    return () => window.removeEventListener("astrogaze:auth-expired",exit);
  },[navigate]);
  return currentSession() ? <Outlet/> : <Navigate to="/signin" replace/>;
}
import AuthPage from "./pages/AuthPage";
import ObservationPage from "./observation/ObservationPage";
import ComparePage from "./pages/ComparePage";
import { MilkyWayAnnouncer } from "./components/MilkyWayCursor";

export default function App() {
  return (
    <>
      <Routes>
      <Route path="/" element={<LandingPage />} />

      <Route path="/signin" element={<AuthPage mode="login" />} />
      <Route path="/signup" element={<AuthPage mode="signup" />} />
      <Route path="/auth/callback" element={<AuthCallback/>}/>
      <Route path="/forgot-password" element={<Recover/>}/>
      <Route element={<Member/>}>
      <Route path="/dashboard" element={<Dashboard/>}/>
      <Route path="/notifications" element={<Notifications/>}/>
      <Route path="/community/discover" element={<Community/>}/>
      <Route path="/profile/edit" element={<Profile/>}/>
      <Route path="/plan/new" element={<ObservationPage />} />
      <Route path="/plan/:id/edit" element={<ObservationPage />} />
      <Route path="/plan/:id/compare" element={<ComparePage />} />
      <Route path="/plans" element={<SavedPlansPage />} />
      <Route path="/history" element={<TripLogPage />} />
      <Route path="/community" element={<CommunityPage />} />
      <Route path="/profile" element={<ProfilePage />} />
      <Route path="/darkness" element={<Conditions/>} />
      <Route path="/trip/:tripId" element={<TripPage/>} />
      </Route>
      </Routes>
      <MilkyWayAnnouncer />
    </>
  );
}
