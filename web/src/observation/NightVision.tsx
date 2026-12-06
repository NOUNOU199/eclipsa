import { createContext, useContext, useEffect, useLayoutEffect, useState, type ReactNode } from "react";
import { Moon } from "lucide-react";

const storageKey = "astrogaze.nightVision.v1";
const NightVision = createContext({ enabled: false, toggle: () => {} });

function readPreference() {
  try {
    return window.localStorage.getItem(storageKey) === "1";
  } catch {
    return false;
  }
}

export function NightVisionProvider({ children }: { children: ReactNode }) {
  const [enabled, setEnabled] = useState(readPreference);
  useLayoutEffect(() => {
    document.documentElement.toggleAttribute("data-night-vision", enabled);
    return () => document.documentElement.removeAttribute("data-night-vision");
  }, [enabled]);

  useEffect(() => {
    const sync = (event: StorageEvent) => {
      if (event.key === storageKey || event.key === null) setEnabled(readPreference());
    };
    window.addEventListener("storage", sync);
    return () => window.removeEventListener("storage", sync);
  }, []);

  function toggle() {
    const next = !enabled;
    setEnabled(next);
    try {
      window.localStorage.setItem(storageKey, next ? "1" : "0");
    } catch {
      // The current page can still use the preference.
    }
  }

  return <NightVision.Provider value={{ enabled, toggle }}>{children}</NightVision.Provider>;
}

export function useNightVision() {
  return useContext(NightVision);
}

export function NightVisionToggle({ className = "" }: { className?: string }) {
  const { enabled, toggle } = useNightVision();
  return (
    <button type="button" className={`night-vision-toggle ${className}`.trim()} aria-pressed={enabled} onClick={toggle}>
      <Moon size={16} aria-hidden="true" />
      <span>Night vision</span>
    </button>
  );
}
