import { vi, describe, expect, it } from "vitest";
import { normalizeQuery, catalogueService } from "../../services/catalogueService";
import {
  crossesMidnight,
  formatMinutes,
  parseTimeToMinutes,
  toggleSelectedDate,
  windowMinutes,
} from "../time";
import { createEmptyRequest, makeTarget, suggestedDuration } from "../defaults";
import { validateRequest } from "../validation";
import { freezeRequest } from "../freeze";
import { destinationPoint, distanceKm } from "../geo";
import type { ObservationRequest } from "../types";

function completeRequest(): ObservationRequest {
  const request = createEmptyRequest();
  request.start = {
    label: "Algiers, Algeria",
    lat: 36.7538,
    lng: 3.0588,
    source: "search",
    timeZone: "Africa/Algiers",
  };
  request.targets = [
    {
      ...makeTarget({ name: "Orion Nebula", category: "nebula", catalogueId: "M42" }),
      durationMin: 30,
    },
  ];
  request.dates = ["2999-01-01"];
  request.earliestDeparture = "19:00";
  request.latestReturnHome = "02:00";
  request.searchMode = "fixed_site";
  request.fixedSite = { label: "Chréa", lat: 36.42, lng: 2.87 };
  request.maxTravelMinutesOneWay = 120;
  request.equipment.type = "naked_eye";
  request.equipment.setupTimeMin = 0;
  request.transport.mode = "car";
  request.transport.parking = "preferred";
  return request;
}

vi.mock("../../services/api", () => ({
  query: (values: Record<string, string>) => new URLSearchParams(values).toString(),
  api: async (path: string, options: {signal?: AbortSignal}) => {
    options.signal?.throwIfAborted();
    const q = new URL(path, "http://localhost").searchParams.get("q");
    return q === "m 42" ? [{id:"test-target", sourceId:"M42", name:"Orion Nebula", commonName:null, objectType:"nebula", apparentMagnitude:4}] : [];
  },
}));

describe("catalogue normalisation", () => {
  it("normalises catalogue ids and common aliases", () => {
    expect(normalizeQuery("m 42")).toBe("m42");
    expect(normalizeQuery("M42")).toBe("m42");
    expect(normalizeQuery("messier 42")).toBe("m42");
    expect(normalizeQuery("ngc 7000")).toBe("ngc7000");
  });

  it("finds M42 for m 42", async () => {
    const result = await catalogueService.search({
      query: "m 42",
      category: "all",
    });
    expect(result.items[0]?.catalogueId).toBe("M42");
  });

  it("aborts a stale request via AbortController", async () => {
    const controller = new AbortController();
    controller.abort();
    await expect(
      catalogueService.search({
        query: "m42",
        category: "all",
        signal: controller.signal,
      })
    ).rejects.toMatchObject({ name: "AbortError" });
  });
});

describe("time and midnight crossing", () => {
  it("treats a return earlier than departure as the next day", () => {
    expect(windowMinutes("19:00", "02:00")).toBe(420);
    expect(crossesMidnight("19:00", "02:00")).toBe(true);
    expect(crossesMidnight("19:00", "23:00")).toBe(false);
  });

  it("treats equal times as a full day window", () => {
    expect(windowMinutes("19:00", "19:00")).toBe(1440);
  });

  it("formats durations with tabular-friendly text", () => {
    expect(formatMinutes(90)).toBe("1 h 30 min");
    expect(formatMinutes(420)).toBe("7 h");
    expect(parseTimeToMinutes("02:00")).toBe(120);
    expect(parseTimeToMinutes("99:99")).toBeNull();
  });
});

describe("multi-date selection", () => {
  it("toggles individual dates without creating a range", () => {
    const first = toggleSelectedDate([], "2999-01-05");
    const second = toggleSelectedDate(first, "2999-01-12");
    expect(second).toEqual(["2999-01-05", "2999-01-12"]);
    expect(toggleSelectedDate(second, "2999-01-05")).toEqual(["2999-01-12"]);
  });
});

describe("duration defaults", () => {
  it("suggests longer times for photography", () => {
    expect(suggestedDuration("nebula", "photography")).toBeGreaterThan(
      suggestedDuration("nebula", "visual")
    );
    const target = makeTarget({ name: "M42", category: "nebula" });
    expect(target.durationIsDefault).toBe(true);
    expect(target.durationMin).toBeGreaterThanOrEqual(5);
  });
});

describe("validation rules", () => {
  it("accepts a complete request", () => {
    expect(validateRequest(completeRequest())).toHaveLength(0);
  });

  it("requires a starting location", () => {
    const request = completeRequest();
    request.start = null;
    expect(validateRequest(request).some((i) => i.id === "start-required")).toBe(true);
  });

  it("requires a target or a confirmed beginner goal", () => {
    const request = completeRequest();
    request.targets = [];
    expect(validateRequest(request).some((i) => i.id === "targets-required")).toBe(true);
    request.beginnerGoal = "galaxies";
    request.beginnerGoalConfirmed = true;
    expect(validateRequest(request).some((i) => i.id === "targets-required")).toBe(false);
  });

  it("requires at least one non-past date", () => {
    const request = completeRequest();
    request.dates = [];
    expect(validateRequest(request).some((i) => i.id === "dates-required")).toBe(true);
    request.dates = ["2000-01-01"];
    const issues = validateRequest(request);
    expect(issues.some((i) => i.id === "dates-required")).toBe(true);
    expect(issues.some((i) => i.id === "dates-past")).toBe(true);
  });

  it("requires both departure and return times but allows midnight crossing", () => {
    const request = completeRequest();
    request.earliestDeparture = null;
    expect(validateRequest(request).some((i) => i.id === "departure-missing")).toBe(true);
    request.earliestDeparture = "19:00";
    request.latestReturnHome = "02:00";
    expect(
      validateRequest(request).some((i) => i.id === "return-missing")
    ).toBe(false);
  });

  it("validates target durations and event ordering", () => {
    const request = completeRequest();
    request.targets[0].durationMin = 2;
    expect(validateRequest(request).some((i) => i.id.startsWith("duration-"))).toBe(true);
    request.targets[0].durationMin = 30;
    request.targets[0].eventWindow = {
      id: "e1",
      start: "2999-01-01T22:00",
      end: "2999-01-01T21:00",
      note: "",
    };
    expect(validateRequest(request).some((i) => i.id.startsWith("event-order-"))).toBe(true);
  });

  it("flags a clearly impossible time budget only", () => {
    const request = completeRequest();
    request.targets[0].durationMin = 600;
    expect(validateRequest(request).some((i) => i.id === "time-budget")).toBe(true);
  });

  it("warns about photography with visual-only equipment", () => {
    const request = completeRequest();
    request.targets[0].technique = "photography";
    expect(
      validateRequest(request).some((i) => i.id === "equipment-photography")
    ).toBe(true);
  });

  it("warns about meridian flip on a non-equatorial mount", () => {
    const request = completeRequest();
    request.equipment.type = "telescope";
    request.equipment.telescope.mount = "alt_az";
    request.equipment.telescope.tracking = "two_axis_goto";
    request.equipment.telescope.meridianFlipNeeded = "yes";
    expect(
      validateRequest(request).some((i) => i.id === "equipment-meridian")
    ).toBe(true);
  });

  it("keeps unknown equipment unknown instead of inventing values", () => {
    const request = completeRequest();
    request.equipment.type = "telescope";
    request.unknowns = ["equipment.telescope"];
    const issues = validateRequest(request);
    expect(issues.some((i) => i.id === "equipment-mount")).toBe(false);
    expect(issues.some((i) => i.id === "equipment-tracking")).toBe(false);
  });

  it("enforces search-mode requirements", () => {
    const around = completeRequest();
    around.searchMode = "around_areas";
    around.fixedSite = null;
    expect(validateRequest(around).some((i) => i.id === "areas-required")).toBe(true);

    const fixed = completeRequest();
    fixed.searchMode = "fixed_site";
    fixed.fixedSite = null;
    expect(validateRequest(fixed).some((i) => i.id === "fixed-required")).toBe(true);

    const anywhere = completeRequest();
    anywhere.searchMode = "anywhere_within_travel_limit";
    anywhere.maxTravelMinutesOneWay = null;
    expect(validateRequest(anywhere).some((i) => i.id === "travel-required")).toBe(true);
  });

  it("validates every chosen instrument after a legacy combined profile is edited", () => {
    const request = completeRequest();
    request.equipment.type = "telescope_camera";
    request.equipment.types = ["binoculars", "telescope", "camera"];
    request.targets[0].technique = "photography";

    const ids = validateRequest(request).map((issue) => issue.id);
    expect(ids).toContain("equipment-binoculars");
    expect(ids).toContain("equipment-mount");
    expect(ids).toContain("equipment-camera");
    expect(ids).not.toContain("equipment-photography");

    const frozen = freezeRequest(request);
    request.equipment.types.pop();
    expect(frozen.gearSnapshot?.types).toEqual(["binoculars", "telescope", "camera"]);
  });

  it("does not block older drafts with incomplete transport fields", () => {
    const request = completeRequest();
    request.transport.mode = "walking";
    request.transport.walkLimit = null;
    expect(validateRequest(request).filter((issue) => issue.severity === "error")).toEqual([]);
    request.transport.mode = "other";
    request.transport.otherText = "";
    expect(validateRequest(request).filter((issue) => issue.severity === "error")).toEqual([]);
  });

  it("never mutates or silently changes the request", () => {
    const request = completeRequest();
    request.targets[0].durationMin = 2;
    request.dates = ["2000-01-01"];
    const before = JSON.parse(JSON.stringify(request));
    validateRequest(request);
    expect(JSON.parse(JSON.stringify(request))).toEqual(before);
  });
});

describe("gear snapshot", () => {
  it("is an immutable deep clone of the equipment at freeze time", () => {
    const request = completeRequest();
    request.equipment.telescope.apertureMm = "200";
    const frozen = freezeRequest(request, "2999-01-01T00:00:00.000Z");
    expect(frozen.status).toBe("frozen");
    expect(frozen.gearSnapshot).toBeDefined();
    expect(frozen.gearSnapshot).not.toBe(request.equipment);
    frozen.gearSnapshot!.telescope.apertureMm = "999";
    expect(frozen.gearSnapshot!.telescope.apertureMm).toBe("999");
    expect(frozen.equipment.telescope.apertureMm).toBe("200");
  });
});

describe("geodesic radius", () => {
  it("keeps circle radius in km within 1% at different latitudes", () => {
    for (const center of [
      { lat: 0, lng: 0 },
      { lat: 64.1466, lng: -21.9426 },
    ]) {
      for (const radius of [1, 30, 200]) {
        const edge = destinationPoint(center, radius, 90);
        expect(distanceKm(center, edge)).toBeCloseTo(radius, 1);
        expect(Math.abs(distanceKm(center, edge) - radius) / radius).toBeLessThan(
          0.01
        );
      }
    }
  });
});
