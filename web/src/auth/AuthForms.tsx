import { useLocation } from "react-router-dom";
import {
  useEffect,
  useRef,
  useState,
  type FormEvent,
  type ReactNode,
} from "react";
import { authStrings } from "./authStrings";
import { authService, takeAuthReturn } from "./authService";

type AuthMode = "login" | "signup";
type FieldName = "name" | "email" | "password";
type Errors = Partial<Record<FieldName, string>>;

type AuthFormProps = {
  mode: AuthMode;
  active: boolean;
  onNavigate: (mode: AuthMode) => void;
};

function GoogleIcon() {
  return (
    <svg
      className="auth-google__icon"
      width="18"
      height="18"
      viewBox="0 0 24 24"
      aria-hidden="true"
      focusable="false"
    >
      <path
        fill="#4285F4"
        d="M21.6 12.23c0-.71-.06-1.4-.18-2.07H12v3.92h5.38a4.6 4.6 0 0 1-1.99 3.02v2.54h3.22c1.89-1.74 2.99-4.3 2.99-7.41Z"
      />
      <path
        fill="#34A853"
        d="M12 22c2.7 0 4.96-.9 6.61-2.36l-3.22-2.54c-.9.6-2.05.95-3.39.95-2.6 0-4.81-1.76-5.6-4.13H3.07v2.62A9.99 9.99 0 0 0 12 22Z"
      />
      <path
        fill="#FBBC05"
        d="M6.4 13.92a6 6 0 0 1 0-3.84V7.46H3.07a10 10 0 0 0 0 9.08l3.33-2.62Z"
      />
      <path
        fill="#EA4335"
        d="M12 5.95c1.47 0 2.79.51 3.83 1.5l2.87-2.87A9.63 9.63 0 0 0 12 2a9.99 9.99 0 0 0-8.93 5.46l3.33 2.62C7.19 7.71 9.4 5.95 12 5.95Z"
      />
    </svg>
  );
}

function EyeIcon({ hidden }: { hidden: boolean }) {
  return (
    <svg
      width="18"
      height="18"
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      strokeWidth="1.7"
      strokeLinecap="round"
      strokeLinejoin="round"
      aria-hidden="true"
      focusable="false"
    >
      {hidden ? (
        <>
          <path d="m3 3 18 18" />
          <path d="M10.6 10.7a2 2 0 0 0 2.8 2.8" />
          <path d="M9.9 5.2A10.9 10.9 0 0 1 12 5c5.6 0 9 7 9 7a15.7 15.7 0 0 1-2.1 3.1" />
          <path d="M6.6 6.6A16.2 16.2 0 0 0 3 12s3.4 7 9 7a10.6 10.6 0 0 0 4.5-1" />
        </>
      ) : (
        <>
          <path d="M3 12s3.4-7 9-7 9 7 9 7-3.4 7-9 7-9-7-9-7Z" />
          <circle cx="12" cy="12" r="2.8" />
        </>
      )}
    </svg>
  );
}

function CheckIcon() {
  return (
    <svg
      width="16"
      height="16"
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      strokeWidth="2"
      strokeLinecap="round"
      strokeLinejoin="round"
      aria-hidden="true"
      focusable="false"
    >
      <path d="m5 12.5 4.2 4.2L19 6.8" />
    </svg>
  );
}

function ArrowIcon() {
  return (
    <span className="auth-arrow" aria-hidden="true">
      →
    </span>
  );
}

function Spinner() {
  return <span className="auth-spinner" aria-hidden="true" />;
}

type FieldProps = {
  id: string;
  label: string;
  type: "text" | "email" | "password";
  value: string;
  placeholder: string;
  error?: string;
  disabled: boolean;
  autoComplete: string;
  inputMode?: "text" | "email";
  autoFocus?: boolean;
  onChange: (value: string) => void;
  onBlur: () => void;
  rightSlot?: ReactNode;
};

function Field({
  id,
  label,
  type,
  value,
  placeholder,
  error,
  disabled,
  autoComplete,
  inputMode,
  autoFocus,
  onChange,
  onBlur,
  rightSlot,
}: FieldProps) {
  const errorId = `${id}-error`;
  return (
    <div className="auth-field">
      <label className="auth-label" htmlFor={id}>
        {label}
      </label>
      <div className="auth-input-wrap">
        <input
          id={id}
          className={`auth-input${error ? " is-invalid" : ""}${
            rightSlot ? " has-action" : ""
          }`}
          type={type}
          value={value}
          placeholder={placeholder}
          disabled={disabled}
          autoComplete={autoComplete}
          inputMode={inputMode}
          autoFocus={autoFocus}
          aria-invalid={error ? "true" : undefined}
          aria-describedby={error ? errorId : undefined}
          onChange={(event) => onChange(event.target.value)}
          onBlur={onBlur}
        />
        {rightSlot}
      </div>
      <span id={errorId} className="auth-field__error" aria-live="polite">
        {error ?? ""}
      </span>
    </div>
  );
}

function passwordScore(password: string): number {
  if (!password) return 0;
  if (password.length < 8) return 1;
  if (password.length >= 10 && /[^A-Za-z0-9]/.test(password)) return 3;
  if (/\d/.test(password) || /[A-Z]/.test(password)) return 2;
  return 2;
}

function validateField(
  name: FieldName,
  value: string,
  mode: AuthMode
): string | undefined {
  const errors = authStrings.commonErrors;
  const trimmed = value.trim();

  if (name === "name") {
    if (!trimmed) return errors.nameRequired;
    if (trimmed.length < 2) return errors.nameShort;
  }

  if (name === "email") {
    if (!trimmed) return errors.emailRequired;
    if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(trimmed)) {
      return errors.emailInvalid;
    }
  }

  if (name === "password") {
    if (!value) return errors.passwordRequired;
    if (mode === "signup" && value.length < 8) return errors.passwordShort;
  }

  return undefined;
}

export default function AuthForm({ mode, active, onNavigate }: AuthFormProps) {
  const copy = authStrings[mode];
  const { state } = useLocation();
  const formId = `auth-${mode}`;
  const [name, setName] = useState("");
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [showPassword, setShowPassword] = useState(false);
  const [errors, setErrors] = useState<Errors>({});
  const [formError, setFormError] = useState<string | null>(null);
  const [submitting, setSubmitting] = useState(false);
  const [googleLoading, setGoogleLoading] = useState(false);
  const [success, setSuccess] = useState(false);
  const [notice, setNotice] = useState(state?.passwordUpdated ? "Password updated. Sign in with your new password." : "");
  const redirect = useRef(0);
  const firstField = useRef<HTMLInputElement>(null);

  const busy = submitting || googleLoading || success;

  useEffect(() => {
    if (!active) return;
    if (!window.matchMedia("(min-width: 768px)").matches) return;
    const timer = window.setTimeout(() => {
      firstField.current?.focus();
    }, 120);
    return () => window.clearTimeout(timer);
  }, [active]);

  useEffect(() => {
    return () => window.clearTimeout(redirect.current);
  }, []);

  const validate = (): Errors => {
    const next: Errors = {};
    if (mode === "signup") {
      const nameError = validateField("name", name, mode);
      if (nameError) next.name = nameError;
    }
    const emailError = validateField("email", email, mode);
    if (emailError) next.email = emailError;
    const passwordError = validateField("password", password, mode);
    if (passwordError) next.password = passwordError;
    return next;
  };

  const finish = () => {
    setSuccess(true);
    redirect.current = window.setTimeout(() => {
      window.location.assign(takeAuthReturn());
    }, 900);
  };

  const handleSubmit = async (event: FormEvent<HTMLFormElement>) => {
    event.preventDefault();
    if (busy) return;

    const nextErrors = validate();
    setErrors(nextErrors);
    setFormError(null);

    const firstError = (Object.keys(nextErrors) as FieldName[])[0];
    if (firstError) {
      window.requestAnimationFrame(() => {
        document.getElementById(`${formId}-${firstError}`)?.focus();
      });
      return;
    }

    setSubmitting(true);
    try {
      if (mode === "signup") {
        if (!(await authService.signUp({ name: name.trim(), email, password }))) {
          setNotice("Check your email to confirm your account, then sign in.");
          setSubmitting(false);
          return;
        }
      } else {
        await authService.signIn({ email, password });
      }
      finish();
    } catch (error) {
      setFormError(error instanceof Error ? error.message : authStrings.commonErrors.server);
      setSubmitting(false);
    }
  };

  const handleGoogle = async () => {
    if (busy) return;
    setGoogleLoading(true);
    setFormError(null);
    try {
      await authService.signInWithGoogle();
    } catch (error) {
      setFormError(error instanceof Error ? error.message : authStrings.commonErrors.server);
      setGoogleLoading(false);
    }
  };

  const handleBlur = (field: FieldName, value: string) => {
    const error = validateField(field, value, mode);
    setErrors((previous) => ({
      ...previous,
      [field]: error,
    }));
  };

  const score = passwordScore(password);
  const strengthLabels = [
    authStrings.signup.strengthEmpty,
    authStrings.signup.strengthWeak,
    authStrings.signup.strengthGood,
    authStrings.signup.strengthStrong,
  ];

  return (
    <form
      id={formId}
      className="auth-form"
      onSubmit={handleSubmit}
      noValidate
      aria-labelledby={`${formId}-heading`}
    >
      <p className="auth-eyebrow">{copy.eyebrow}</p>
      <h1 id={`${formId}-heading`} className="auth-heading">
        {copy.heading}
      </h1>

      {notice ? <p role="status">{notice}</p> : null}
      {formError ? (
        <div className="auth-alert" role="alert">
          {formError}
        </div>
      ) : null}

      {import.meta.env.VITE_ASTROGAZE_GOOGLE_AUTH === "true" && <>
      <button
        type="button"
        className="auth-google"
        onClick={handleGoogle}
        disabled={busy}
      >
        {googleLoading ? <Spinner /> : <GoogleIcon />}
        <span>{authStrings.google}</span>
      </button>

      <div className="auth-divider" aria-hidden="true">
        <span>{authStrings.divider}</span>
      </div>
      </>}

      <div className="auth-fields">
        {mode === "signup" ? (
          <Field
            id={`${formId}-name`}
            label={authStrings.signup.nameLabel}
            type="text"
            value={name}
            placeholder={authStrings.signup.namePlaceholder}
            error={errors.name}
            disabled={busy}
            autoComplete="name"
            inputMode="text"
            onChange={setName}
            onBlur={() => handleBlur("name", name)}
            rightSlot={null}
          />
        ) : null}

        <Field
          id={`${formId}-email`}
          label={copy.emailLabel}
          type="email"
          value={email}
          placeholder={copy.emailPlaceholder}
          error={errors.email}
          disabled={busy}
          autoComplete="email"
          inputMode="email"
          autoFocus={active && mode === "login"}
          onChange={setEmail}
          onBlur={() => handleBlur("email", email)}
          rightSlot={null}
        />

        <Field
          id={`${formId}-password`}
          label={copy.passwordLabel}
          type={showPassword ? "text" : "password"}
          value={password}
          placeholder={copy.passwordPlaceholder}
          error={errors.password}
          disabled={busy}
          autoComplete={mode === "signup" ? "new-password" : "current-password"}
          inputMode="text"
          autoFocus={active && mode === "signup"}
          onChange={setPassword}
          onBlur={() => handleBlur("password", password)}
          rightSlot={
            <button
              type="button"
              className="auth-eye"
              aria-label={
                showPassword
                  ? authStrings.hidePassword
                  : authStrings.showPassword
              }
              aria-pressed={showPassword}
              disabled={busy}
              onClick={() => setShowPassword((value) => !value)}
            >
              <EyeIcon hidden={showPassword} />
            </button>
          }
        />

        {mode === "signup" ? (
          <div className="auth-strength">
            <div className="auth-strength__bars" aria-hidden="true">
              {[0, 1, 2].map((bar) => (
                <span
                  className={`auth-strength__bar${
                    bar < score ? " is-filled" : ""
                  }`}
                  key={bar}
                />
              ))}
            </div>
            <span className="auth-strength__label">
              {strengthLabels[score]}
            </span>
          </div>
        ) : (
          <div className="auth-forgot">
            <a href="/forgot-password">
              {authStrings.login.forgotPassword}
            </a>
          </div>
        )}
      </div>

      <button
        type="submit"
        className={`auth-submit${success ? " is-success" : ""}`}
        disabled={busy}
      >
        {success ? (
          <>
            <CheckIcon />
            <span>{copy.success}</span>
          </>
        ) : submitting ? (
          <>
            <Spinner />
            <span>{copy.submitting}</span>
          </>
        ) : (
          <>
            <span>{copy.submit}</span>
            <ArrowIcon />
          </>
        )}
      </button>

      <p className="auth-switch">
        {copy.switchPrompt}{" "}
        <a
          className="auth-link"
          href={mode === "login" ? "/signup" : "/signin"}
          onClick={(event) => {
            event.preventDefault();
            onNavigate(mode === "login" ? "signup" : "login");
          }}
        >
          {copy.switchAction}
        </a>
      </p>

    </form>
  );
}
