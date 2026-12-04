import type { EquipmentConfig } from "../observation/types";
import { createId } from "../observation/defaults";

export type EquipmentProfile = {
  id: string;
  name: string;
  equipment: EquipmentConfig;
  updatedAt: string;
};

/**
 * TODO: replace with the authenticated profile backend. Local only for now.
 */
const KEY = "astrogaze.equipmentProfiles.v1";

function read(): EquipmentProfile[] {
  try {
    const raw = window.localStorage.getItem(KEY);
    if (!raw) return [];
    const parsed = JSON.parse(raw) as unknown;
    return Array.isArray(parsed) ? (parsed as EquipmentProfile[]) : [];
  } catch {
    return [];
  }
}

function write(profiles: EquipmentProfile[]): void {
  try {
    window.localStorage.setItem(KEY, JSON.stringify(profiles));
  } catch {
    /* ignore quota errors */
  }
}

export const equipmentProfileService = {
  list(): EquipmentProfile[] {
    return read().sort((a, b) => b.updatedAt.localeCompare(a.updatedAt));
  },
  save(name: string, equipment: EquipmentConfig): EquipmentProfile {
    const profile: EquipmentProfile = {
      id: createId("profile"),
      name,
      equipment: JSON.parse(JSON.stringify(equipment)) as EquipmentConfig,
      updatedAt: new Date().toISOString(),
    };
    write([profile, ...read()]);
    return profile;
  },
  remove(id: string): void {
    write(read().filter((profile) => profile.id !== id));
  },
};
