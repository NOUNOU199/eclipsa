import { useCallback, useEffect, useState } from "react";
import { getDashboard } from "./mock";
import { getSession, handleFromEmail } from "../auth/session";
import type { DashboardData } from "./types";

type DashboardState =
  | { status: "loading"; data: null }
  | { status: "error"; data: null }
  | { status: "ready"; data: DashboardData };

export function useDashboardData(empty = false) {
  const [state, setState] = useState<DashboardState>({
    status: "loading",
    data: null,
  });
  const [reloadKey, setReloadKey] = useState(0);

  useEffect(() => {
    let active = true;

    getDashboard(empty)
      .then((result) => {
        if (!active) return;
        const session = getSession();
        const merged: DashboardData = session
          ? {
              ...result,
              observer: {
                ...result.observer,
                displayName: session.name,
                firstName: session.name.split(" ")[0],
                handle: handleFromEmail(session.email),
              },
            }
          : result;
        setState({ status: "ready", data: merged });
      })
      .catch(() => {
        if (!active) return;
        setState({ status: "error", data: null });
      });

    return () => {
      active = false;
    };
  }, [empty, reloadKey]);

  const reload = useCallback(() => {
    setState({ status: "loading", data: null });
    setReloadKey((key) => key + 1);
  }, []);

  return { ...state, reload };
}
