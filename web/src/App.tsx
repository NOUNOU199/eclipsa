import { Route, Routes } from "react-router-dom";
import LandingPage from "./pages/LandingPage";
import Dashboard from "./pages/Dashboard";
import SavedPlansPage from "./pages/SavedPlansPage";
import TripLogPage from "./pages/TripLogPage";
import CommunityPage from "./pages/CommunityPage";
import ProfilePage from "./pages/ProfilePage";
import { AuthCallback, Recover, Conditions, Notifications, TripPage, Community, SharedActivity, Profile } from "./integration/Workspace";
import { Link, Navigate, Outlet, useLocation, useNavigate } from "react-router-dom";
import { useEffect } from "react";
import { currentSession } from "./services/api";
import { rememberAuthReturn } from "./auth/authService";
import "./integration/workspace.css";
import "./styles/night-vision.css";
import { NightVisionProvider, NightVisionToggle } from "./observation/NightVision";
function Member() {
  const navigate = useNavigate();
  const { pathname, search, hash } = useLocation();
  const destination = pathname + search + hash;
  useEffect(() => {
    const exit = () => {
      rememberAuthReturn(destination);
      navigate("/signin", { replace: true });
    };
    window.addEventListener("astrogaze:auth-expired", exit);
    return () => window.removeEventListener("astrogaze:auth-expired", exit);
  }, [destination, navigate]);
  return currentSession() ? <Outlet /> : <SignInRequired destination={destination} />;
}

function SignInRequired({ destination }: { destination: string }) {
  useEffect(() => rememberAuthReturn(destination), [destination]);
  return <Navigate to="/signin" replace />;
}

function NotFound() {
  const signedIn = currentSession();
  return (
    <main className="integrated int-narrow">
      <div className="int-page-heading">
        <h1>Page unavailable</h1>
        <NightVisionToggle />
      </div>
      <p>Check the address or return to AstroGaze to keep planning.</p>
      <Link className="int-link" to={signedIn ? "/dashboard" : "/"}>
        {signedIn ? "Back to dashboard" : "Back to home"}
      </Link>
    </main>
  );
}

import AuthPage from "./pages/AuthPage";
import ObservationPage from "./observation/ObservationPage";
import ComparePage from "./pages/ComparePage";
import { MilkyWayAnnouncer } from "./components/MilkyWayCursor";

export default function App() {
  return (
    <NightVisionProvider>
      <Routes>
      <Route path="/" element={<LandingPage />} />

      <Route path="/signin" element={<AuthPage mode="login" />} />
      <Route path="/signup" element={<AuthPage mode="signup" />} />
      <Route path="/auth/callback" element={<AuthCallback/>}/>
      <Route path="/forgot-password" element={<Recover/>}/>
      <Route element={<Member/>}>
      <Route path="/dashboard" element={<Dashboard/>}/>
      <Route path="/notifications" element={<Notifications/>}/>
      <Route path="/community/activity/:activityId" element={<SharedActivity/>}/>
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
      <Route path="*" element={<NotFound/>}/>
      </Routes>
      <MilkyWayAnnouncer />
    </NightVisionProvider>
  );
}
