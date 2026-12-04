import { CATALOGUE } from "./catalogue.data";
import type {
  BeginnerGoal,
  CatalogueObject,
  CategoryFilter,
  TargetCategory,
} from "../observation/types";

/**
 * Normalises user input and catalogue identifiers for tolerant matching:
 * "m 42" / "messier 42" / "M42" all become "m42"; "ngc 7000" -> "ngc7000".
 */
export function normalizeQuery(raw: string): string {
  let value = raw.toLowerCase().trim();
  value = value.replace(/messier\s*/g, "m");
  value = value.replace(/[^a-z0-9]/g, "");
  value = value.replace(/^m(\d+)$/, "m$1");
  return value;
}

function keySet(object: CatalogueObject): string[] {
  const keys = [
    object.name,
    object.catalogueId ?? "",
    ...object.aliases,
  ];
  return keys.map(normalizeQuery).filter(Boolean);
}

const INDEX = CATALOGUE.map((object) => ({ object, keys: keySet(object) }));

export type SearchParams = {
  query: string;
  category: CategoryFilter;
  limit?: number;
  signal?: AbortSignal;
};

export type SearchResult = {
  items: CatalogueObject[];
  total: number;
};

function latency(signal?: AbortSignal): Promise<void> {
  return new Promise((resolve, reject) => {
    const timer = setTimeout(resolve, 180);
    if (signal) {
      const onAbort = () => {
        clearTimeout(timer);
        reject(new DOMException("Aborted", "AbortError"));
      };
      if (signal.aborted) onAbort();
      else signal.addEventListener("abort", onAbort, { once: true });
    }
  });
}

function matches(
  object: CatalogueObject,
  keys: string[],
  query: string,
  category: CategoryFilter
): boolean {
  if (category !== "all" && object.category !== category) return false;
  if (!query) return true;
  if (keys.some((key) => key.includes(query))) return true;
  return object.description.toLowerCase().includes(query);
}

/**
 * TODO: replace with a real catalogue API. The interface is intentionally
 * small so only this file needs to change.
 */
export const catalogueService = {
  async search({ query, category, limit = 7, signal }: SearchParams) {
    await latency(signal);
    const normalized = normalizeQuery(query);
    const items = INDEX.filter(({ object, keys }) =>
      matches(object, keys, normalized, category)
    ).map(({ object }) => object);
    return { items: items.slice(0, limit), total: items.length } as SearchResult;
  },

  async browse(category: CategoryFilter, page = 0, pageSize = 8) {
    const all =
      category === "all"
        ? CATALOGUE
        : CATALOGUE.filter((object) => object.category === category);
    const start = page * pageSize;
    return {
      items: all.slice(start, start + pageSize),
      total: all.length,
      hasMore: start + pageSize < all.length,
    };
  },

  async suggestForGoal(goal: BeginnerGoal): Promise<CatalogueObject[]> {
    const byGoal: Record<BeginnerGoal, (object: CatalogueObject) => boolean> = {
      planets: (object) => object.category === "planet",
      galaxies: (object) =>
        object.category === "galaxy" ||
        (object.category === "constellation" &&
          ["Andromeda", "Triangulum"].some((n) => object.name.includes(n))),
      nebulae: (object) => object.category === "nebula",
      clusters: (object) => object.category === "cluster",
      naked_eye_bright: (object) => Boolean(object.nakedEye),
    };
    const filter = byGoal[goal];
    return CATALOGUE.filter(filter).slice(0, 8);
  },

  getById(id: string): CatalogueObject | undefined {
    return CATALOGUE.find((object) => object.id === id);
  },
};

export function categoryForBeginnerGoal(
  goal: BeginnerGoal
): TargetCategory | null {
  switch (goal) {
    case "planets":
      return "planet";
    case "galaxies":
      return "galaxy";
    case "nebulae":
      return "nebula";
    case "clusters":
      return "cluster";
    default:
      return null;
  }
}
