import { useSyncExternalStore } from "react";

const STORAGE_KEY = "astrogaze.effects.milkyway";

function systemPrefersReducedMotion(): boolean {
  if (typeof window === "undefined") return false;
  return window.matchMedia("(prefers-reduced-motion: reduce)").matches;
}

function readStoredPreference(): boolean | null {
  try {
    const value = window.localStorage.getItem(STORAGE_KEY);
    if (value === "1") return true;
    if (value === "0") return false;
  } catch {
    /* storage may be unavailable */
  }
  return null;
}

let enabled = readStoredPreference() ?? !systemPrefersReducedMotion();
let announcement = "";
let announceTimer = 0;
const listeners = new Set<() => void>();

function emit(): void {
  listeners.forEach((listener) => listener());
}

export function subscribe(listener: () => void): () => void {
  listeners.add(listener);
  return () => {
    listeners.delete(listener);
  };
}

export function getEnabled(): boolean {
  return enabled;
}

export function setEnabled(next: boolean): void {
  enabled = next;
  try {
    window.localStorage.setItem(STORAGE_KEY, next ? "1" : "0");
  } catch {
    /* storage may be unavailable */
  }
  emit();
}

export function toggleEnabled(): void {
  setEnabled(!enabled);
}

export function getAnnouncement(): string {
  return announcement;
}

export function announce(message: string): void {
  announcement = message;
  emit();
  if (announceTimer) window.clearTimeout(announceTimer);
  announceTimer = window.setTimeout(() => {
    announcement = "";
    emit();
  }, 5000);
}

export function useMilkyWayEnabled(): boolean {
  return useSyncExternalStore(subscribe, getEnabled, getEnabled);
}

export function useMilkyWayAnnouncement(): string {
  return useSyncExternalStore(subscribe, getAnnouncement, getAnnouncement);
}
