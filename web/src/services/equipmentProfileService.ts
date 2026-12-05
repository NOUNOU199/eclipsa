import { useState, useEffect, useCallback } from "react";
import { api } from "./api";
import { createEquipmentConfig } from "../observation/defaults";
import type { EquipmentConfig } from "../observation/types";
export function configuration(e: EquipmentConfig) {
  const t = e.telescope,
    instrumentType =
      e.type === "naked_eye"
        ? ("nakedEye" as const)
        : e.type === "telescope_camera"
          ? "telescope"
          : e.type;
  const mount = instrumentType === "camera" ? e.camera : t;
  return {
    exposureSeconds: e.exposureSeconds ?? null,
    instrumentType,
    instrumentTypes: (e.types ?? []).map((t) =>
      t === "naked_eye" ? ("nakedEye" as const) : t,
    ),
    apertureMm:
      Number(
        instrumentType === "binoculars"
          ? e.binoculars.objectiveMm
          : t.apertureMm,
      ) || null,
    focalLengthMm: Number(t.focalLengthMm) || null,
    setupMinutes: e.setupTimeMin,
    mountType: mount.mount,
    tracking:
      mount.tracking === "unknown" || !mount.tracking
        ? null
        : mount.tracking !== "none",
    flipRequired:
      t.meridianFlipNeeded === "unknown" || !t.meridianFlipNeeded
        ? null
        : t.meridianFlipNeeded === "yes",
    flipMinutes: Number(t.meridianFlipBufferMin) || null,
    accessories: e.accessories,
    slewSeconds: e.slewSeconds ?? 30,
  };
}
export type Gear = ReturnType<typeof configuration>;
export function fromGear(g: Gear): EquipmentConfig {
  const e = createEquipmentConfig();
  e.type = g.instrumentType === "nakedEye" ? "naked_eye" : g.instrumentType;
  e.types = g.instrumentTypes?.length
    ? g.instrumentTypes.map((t) => (t === "nakedEye" ? "naked_eye" : t))
    : e.type
      ? [e.type]
      : [];
  e.setupTimeMin = g.setupMinutes ?? 0;
  e.accessories = g.accessories ?? [];
  e.telescope.apertureMm = String(g.apertureMm ?? "");
  e.binoculars.objectiveMm = e.telescope.apertureMm;
  e.telescope.focalLengthMm = String(g.focalLengthMm ?? "");
  e.slewSeconds = g.slewSeconds;
  e.exposureSeconds = g.exposureSeconds ?? undefined;
  e.telescope.mount = e.camera.mount = g.mountType;
  e.telescope.tracking = e.camera.tracking =
    g.tracking == null ? "unknown" : g.tracking ? "single_axis" : "none";
  e.telescope.meridianFlipNeeded =
    g.flipRequired == null ? "unknown" : g.flipRequired ? "yes" : "no";
  e.telescope.meridianFlipBufferMin = String(g.flipMinutes ?? "");
  return e;
}
type Profile = { id: string; name: string; configuration: Gear };
export function useEquipmentProfiles() {
  const [profiles, setProfiles] = useState<
    { id: string; name: string; equipment: EquipmentConfig }[]
  >([]);
  const [error, setError] = useState("");
  const reload = useCallback(
    () =>
      api<Profile[]>("/me/equipment")
        .then((rows) => {
          setProfiles(
            rows.map((p) => ({ ...p, equipment: fromGear(p.configuration) })),
          );
          setError("");
        })
        .catch((e) => setError(e.message)),
    [],
  );
  useEffect(() => {
    void reload();
  }, [reload]);
  return { profiles, reload, error };
}
export const equipmentProfileService = {
  save: (name: string, e: EquipmentConfig) =>
    api("/me/equipment", {
      method: "POST",
      body: { name, configuration: configuration(e) },
    }),
};
