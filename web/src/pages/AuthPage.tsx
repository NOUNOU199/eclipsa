import { Link, useNavigate } from "react-router-dom";
import { useReducedMotion } from "../hooks/useReducedMotion";
import { useState, type ReactNode } from "react";
import { BrandLockup } from "../components/Brand";
import { NightVisionToggle } from "../observation/NightVision";
import AuthForm from "../auth/AuthForms";
import AuthSlideshow from "../auth/AuthSlideshow";
import { authStrings } from "../auth/authStrings";
import "../styles/auth.css";

type AuthMode = "login" | "signup";

type AuthPageProps = {
  mode: AuthMode;
};

export default function AuthPage({ mode }: AuthPageProps) {
  const navigate = useNavigate();
  return (
    <AuthShell>
      <AuthForm key={mode} mode={mode} active onNavigate={(next) => navigate(next === "login" ? "/signin" : "/signup")} />
    </AuthShell>
  );
}

export function AuthShell({ children }: { children: ReactNode }) {
  const reducedMotion = useReducedMotion();
  const [slideIndex, setSlideIndex] = useState(0);

  return (
    <main className="auth-page">
      <div className="auth-shell">
        <section className="auth-panel" aria-label={authStrings.brand}>
          <header className="auth-panel__top">
            <Link className="auth-brand" to="/" aria-label={`${authStrings.brand} home`}>
              <BrandLockup height={22} />
            </Link>
            <div className="auth-panel__actions">
              <NightVisionToggle />
              <Link className="auth-back" to="/">
                <span aria-hidden="true">←</span>
                <span>{authStrings.backHome}</span>
              </Link>
            </div>
          </header>

          <div className="auth-form-wrap">
            {children}
          </div>
        </section>

        <aside className="auth-visual" aria-label="Gallery">
          <AuthSlideshow
            index={slideIndex}
            onIndexChange={setSlideIndex}
            reducedMotion={reducedMotion}
          />
        </aside>
      </div>
    </main>
  );
}
