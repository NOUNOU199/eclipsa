import type { ObservationRequest } from "../observation/types";

/**
 * Draft persistence interface. Currently localStorage only.
 * TODO: replace with the authenticated backend draft endpoint.
 */
export type DraftService = {
  load(id: string): Promise<ObservationRequest | null>;
  save(request: ObservationRequest): Promise<void>;
  list(): Promise<ObservationRequest[]>;
  delete(id: string): Promise<void>;
  getLastId(): string | null;
};

const STORE_KEY = "astrogaze.observation.drafts.v1";
const LAST_KEY = "astrogaze.observation.lastDraft.v1";

type DraftMap = Record<string, ObservationRequest>;

function readStore(): DraftMap {
  try {
    const raw = window.localStorage.getItem(STORE_KEY);
    if (!raw) return {};
    const parsed = JSON.parse(raw) as unknown;
    if (parsed && typeof parsed === "object") return parsed as DraftMap;
  } catch {
    /* storage unavailable or corrupt: fall through */
  }
  return {};
}

function writeStore(map: DraftMap): void {
  try {
    window.localStorage.setItem(STORE_KEY, JSON.stringify(map));
  } catch {
    /* quota or privacy mode: swallow, UI shows a save warning */
  }
}

export const draftService: DraftService = {
  async load(id) {
    return readStore()[id] ?? null;
  },
  async save(request) {
    const map = readStore();
    map[request.id] = request;
    writeStore(map);
    try {
      window.localStorage.setItem(LAST_KEY, request.id);
    } catch {
      /* ignore */
    }
  },
  async list() {
    return Object.values(readStore()).sort((a, b) =>
      b.updatedAt.localeCompare(a.updatedAt)
    );
  },
  async delete(id) {
    const map = readStore();
    delete map[id];
    writeStore(map);
  },
  getLastId() {
    try {
      return window.localStorage.getItem(LAST_KEY);
    } catch {
      return null;
    }
  },
};
