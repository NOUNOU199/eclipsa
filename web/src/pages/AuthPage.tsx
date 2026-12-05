import { Link, useNavigate } from "react-router-dom";
import { useReducedMotion } from "../hooks/useReducedMotion";
import { useState } from "react";
import StarGlyph from "../components/StarGlyph";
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
  const reducedMotion = useReducedMotion();
  const [slideIndex, setSlideIndex] = useState(0);

  const handleNavigate = (next: AuthMode) => {
    navigate(next === "login" ? "/signin" : "/signup");
  };

  return (
    <main className="auth-page">
      <div className="auth-shell">
        <section className="auth-panel" aria-label={authStrings.brand}>
          <header className="auth-panel__top">
            <Link className="auth-brand" to="/" aria-label={`${authStrings.brand} home`}>
              <StarGlyph className="auth-brand__star" size={12} />
              <span>{authStrings.brand}</span>
            </Link>
            <Link className="auth-back" to="/">
              <span aria-hidden="true">←</span>
              <span>{authStrings.backHome}</span>
            </Link>
          </header>

          <div className="auth-form-wrap">
            <AuthForm
              key={mode}
              mode={mode}
              active
              onNavigate={handleNavigate}
            />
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
