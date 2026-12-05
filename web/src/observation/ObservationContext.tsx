import {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useMemo,
  useReducer,
  useRef,
  useState,
  type ReactNode,
} from "react";
import type { ObservationRequest } from "./types";
import {
  createEmptyRequest,
  createId,
  DEFAULT_EARLIEST_DEPARTURE,
  DEFAULT_LATEST_RETURN,
} from "./defaults";
import { freezeRequest } from "./freeze";
import { draftService } from "../services/draftService";
import { AUTOSAVE_DEBOUNCE_MS } from "../config/features";

type SaveState = "idle" | "saving" | "saved" | "error";

type Toast = {
  id: number;
  message: string;
  actionLabel?: string;
  onAction?: () => void;
  secondaryLabel?: string;
  onSecondary?: () => void;
};

type Patch =
  | Partial<ObservationRequest>
  | ((current: ObservationRequest) => Partial<ObservationRequest>);

type ObservationContextValue = {
  request: ObservationRequest;
  loading: boolean;
  readOnly: boolean;
  update: (patch: Patch) => void;
  freezeForComparison: () => Promise<ObservationRequest>;
  saveNow: () => Promise<boolean>;
  saveState: SaveState;
  lastSavedAt: string | null;
  offline: boolean;
  nightVision: boolean;
  toggleNightVision: () => void;
  notify: (toast: Omit<Toast, "id">) => void;
  toasts: Toast[];
  dismissToast: (id: number) => void;
};

const ObservationContext = createContext<ObservationContextValue | null>(null);

type State = { request: ObservationRequest };
type Action =
  | { type: "update"; patch: Patch }
  | { type: "replace"; request: ObservationRequest };

function reducer(state: State, action: Action): State {
  switch (action.type) {
    case "update": {
      if (state.request.status === "frozen") return state;
      const patch =
        typeof action.patch === "function"
          ? action.patch(state.request)
          : action.patch;
      return {
        request: {
          ...state.request,
          ...patch,
          updatedAt: new Date().toISOString(),
        },
      };
    }
    case "replace":
      return { request: action.request };
    default:
      return state;
  }
}

function readNightVision(): boolean {
  try {
    return window.localStorage.getItem("astrogaze.nightVision.v1") === "1";
  } catch {
    return false;
  }
}

export function ObservationProvider({
  children,
  draftId,
  duplicate = false,
}: {
  children: ReactNode;
  draftId?: string;
  duplicate?: boolean;
}) {
  const [state, dispatch] = useReducer(reducer, undefined, () => ({
    request: createEmptyRequest(),
  }));
  const [loading, setLoading] = useState(Boolean(draftId));
  const [saveState, setSaveState] = useState<SaveState>("idle");
  const [lastSavedAt, setLastSavedAt] = useState<string | null>(null);
  const [offline, setOffline] = useState(
    typeof navigator !== "undefined" ? !navigator.onLine : false
  );
  const [nightVision, setNightVision] = useState(readNightVision);
  const [toasts, setToasts] = useState<Toast[]>([]);
  const toastId = useRef(0);
  const lastSavedSerialized = useRef("");
  const firstRun = useRef(true);
  const freezing = useRef(false);
  const [loadError, setLoadError] = useState("");

  useEffect(() => {
    if (!draftId) {
      setLoading(false);
      return;
    }
    let active = true;
    setLoading(true);
    setLoadError("");
    draftService.load(draftId).then(async (loaded) => {
      if (!active) return;
      if (loaded) {
        let next = loaded;
        if (!next.earliestDeparture || !next.latestReturnHome) {
          next = {
            ...next,
            earliestDeparture:
              next.earliestDeparture ?? DEFAULT_EARLIEST_DEPARTURE,
            latestReturnHome: next.latestReturnHome ?? DEFAULT_LATEST_RETURN,
          };
        }
        if (duplicate) {
          next = {
            ...loaded,
            id: createId("req"),
            status: "draft",
            updatedAt: new Date().toISOString(),
            frozenAt: undefined,
            gearSnapshot: undefined,
            gearSnapshotAt: undefined,
            comparison: undefined,
          };
          await draftService.save(next);
          if (!active) return;
        }
        dispatch({ type: "replace", request: next });
        setLastSavedAt(next.updatedAt);
        lastSavedSerialized.current = JSON.stringify(next);
      }
      setLoading(false);
    }).catch(error => { if (active) { setLoadError(error instanceof Error ? error.message : "Could not open this plan."); setLoading(false); } });
    return () => {
      active = false;
    };
  }, [draftId, duplicate]);

  useEffect(() => {
    if (loading || loadError || state.request.status === "frozen") return;
    if (firstRun.current) {
      firstRun.current = false;
      return;
    }
    const serialized = JSON.stringify(state.request);
    if (serialized === lastSavedSerialized.current) return;
    setSaveState("saving");
    const timer = window.setTimeout(async () => {
      if (freezing.current) return;
      try {
        await draftService.save(state.request);
        lastSavedSerialized.current = serialized;
        setLastSavedAt(state.request.updatedAt);
        setSaveState("saved");
      } catch {
        setSaveState("error");
      }
    }, AUTOSAVE_DEBOUNCE_MS);
    return () => window.clearTimeout(timer);
  }, [state.request, loading, loadError]);

  useEffect(() => {
    const onOnline = () => setOffline(false);
    const onOffline = () => setOffline(true);
    window.addEventListener("online", onOnline);
    window.addEventListener("offline", onOffline);
    return () => {
      window.removeEventListener("online", onOnline);
      window.removeEventListener("offline", onOffline);
    };
  }, []);

  const update = useCallback((patch: Patch) => {
    dispatch({ type: "update", patch });
  }, []);

  const freezeForComparison = useCallback(async () => {
    if (freezing.current) throw new Error("The plan is already being saved.");
    freezing.current = true;
    try {
      const frozen = freezeRequest(state.request);
      await draftService.save(frozen);
      dispatch({ type: "replace", request: frozen });
      return frozen;
    } catch (error) {
      freezing.current = false;
      throw error;
    }
  }, [state.request]);

  const saveNow = useCallback(async () => {
    if (state.request.status === "frozen") return true;
    if (freezing.current) return false;
    setSaveState("saving");
    try {
      await draftService.save(state.request);
      lastSavedSerialized.current = JSON.stringify(state.request);
      setLastSavedAt(state.request.updatedAt);
      setSaveState("saved");
      return true;
    } catch {
      setSaveState("error");
      return false;
    }
  }, [state.request]);

  const toggleNightVision = useCallback(() => {
    setNightVision((value) => {
      const next = !value;
      try {
        window.localStorage.setItem(
          "astrogaze.nightVision.v1",
          next ? "1" : "0"
        );
      } catch {
        /* ignore */
      }
      return next;
    });
  }, []);

  const dismissToast = useCallback((id: number) => {
    setToasts((list) => list.filter((toast) => toast.id !== id));
  }, []);

  const notify = useCallback(
    (toast: Omit<Toast, "id">) => {
      const id = (toastId.current += 1);
      setToasts((list) => [...list, { ...toast, id }]);
      window.setTimeout(() => {
        setToasts((list) => list.filter((item) => item.id !== id));
      }, toast.onAction ? 5000 : 4000);
    },
    []
  );

  const value = useMemo<ObservationContextValue>(
    () => ({
      request: state.request,
      loading,
      readOnly: state.request.status === "frozen",
      update,
      freezeForComparison,
      saveNow,
      saveState,
      lastSavedAt,
      offline,
      nightVision,
      toggleNightVision,
      notify,
      toasts,
      dismissToast,
    }),
    [
      state.request,
      loading,
      update,
      freezeForComparison,
      saveNow,
      saveState,
      lastSavedAt,
      offline,
      nightVision,
      toggleNightVision,
      notify,
      toasts,
      dismissToast,
    ]
  );

  if (loadError) return <main className="integrated"><h1>Could not open plan</h1><p role="alert">{loadError}</p><a href="/plans">Saved plans</a></main>;
  return (
    <ObservationContext.Provider value={value}>
      {children}
    </ObservationContext.Provider>
  );
}

export function useObservation(): ObservationContextValue {
  const context = useContext(ObservationContext);
  if (!context) {
    throw new Error("useObservation must be used inside ObservationProvider");
  }
  return context;
}
