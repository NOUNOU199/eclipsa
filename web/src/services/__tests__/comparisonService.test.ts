import { beforeEach, describe, expect, it, vi } from "vitest";
import { api } from "../api";
import { comparisonFor } from "../comparisonService";

vi.mock("../api", () => ({
  api: vi.fn(),
  currentSession: () => ({ user: { id: "demo-observer" } }),
}));

describe("comparisonFor backend scheduler mode", () => {
  beforeEach(() => vi.mocked(api).mockReset());

  it("uses persisted backend recommendations without requesting the engine", async () => {
    const planId = "plan-demo";
    const targetId = "catalogue-target";
    const planTargetId = "requested-target";
    vi.mocked(api)
      .mockResolvedValueOnce({ inputVersion: 4 } as never)
      .mockResolvedValueOnce({
        id: "backend-comparison",
        plan: {
          inputVersion: 4,
          timeZone: "Africa/Algiers",
          earliestDepartureAt: "2026-12-05T20:00:00Z",
          targets: [{ id: planTargetId, targetId }],
        },
        catalogue: [{ id: targetId, name: "Andromeda Galaxy" }],
        options: [
          {
            id: "site-option",
            rank: 1,
            site: { id: "site-1", name: "Demo site" },
            baseline: { estimatedBortle: 3 },
            conditions: [],
            outbound: { durationSeconds: 600 },
            moonIlluminationPct: 26,
            observedMinutes: 35,
            slots: [
              {
                kind: "observe",
                planTargetId,
                startsAt: "2026-12-05T21:00:00Z",
                endsAt: "2026-12-05T21:35:00Z",
              },
            ],
            reasons: [],
            warnings: [],
          },
        ],
        reasons: [],
      } as never);

    vi.useFakeTimers();
    vi.setSystemTime(new Date("2026-12-06T12:00:00Z"));
    let result;
    try {
      result = await comparisonFor(planId, "2026-12-05", null, "backend");
    } finally {
      vi.useRealTimers();
    }

    expect(api).toHaveBeenNthCalledWith(1, "/plans/plan-demo");
    expect(api).toHaveBeenNthCalledWith(2, "/plans/plan-demo/recommendations?nightDate=2026-12-05", {
      method: "POST",
      body: {
        expectedVersion: 4,
        weather: "organizer",
        packMinutes: 10,
        candidateLimit: 3,
      },
    });
    expect(vi.mocked(api).mock.calls.some(([path]) => path.includes("best-plan"))).toBe(false);
    expect(result).toMatchObject({
      source: "backend",
      comparisonId: "backend-comparison",
      sites: [
        {
          id: "site-option",
          name: "Demo site",
          rank: 1,
          usable: true,
          minutes: 35,
          slots: [{ targetName: "Andromeda Galaxy" }],
        },
      ],
    });
  });
});
