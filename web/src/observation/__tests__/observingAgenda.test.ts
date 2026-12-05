import { describe, expect, it } from "vitest";
import { createEquipmentConfig, makeTarget } from "../defaults";
import { buildObservingAgenda, gearAdvice, MINUTE } from "../observingAgenda";

describe("observing agenda", () => {
  it("fits untimed targets around fixed windows in the trip time zone", () => {
    const arrived = Date.parse("2026-12-04T22:40:00Z");
    const first = { ...makeTarget({ name: "Moon", category: "moon" }), durationMin: 10 };
    const second = { ...makeTarget({ name: "Orion", category: "nebula" }), durationMin: 30 };
    const event = {
      ...makeTarget({ name: "Occultation", category: "other" }),
      durationMin: 15,
      eventWindow: { id: "occ", start: "2026-12-05T00:10", end: "2026-12-05T00:30", note: "" },
    };
    const { blocks, unscheduled } = buildObservingAgenda([first, second, event], arrived, 10, "Africa/Algiers");
    expect(blocks.map(({ label, start }) => [label, (start - arrived) / MINUTE])).toEqual([
      ["Set up equipment", 0], ["Moon", 10], ["Occultation", 30], ["Orion", 45],
    ]);
    expect(unscheduled).toEqual([]);
  });

  it("flags an event that has ended by the time equipment setup is complete", () => {
    const arrived = Date.parse("2026-12-04T19:00:00Z");
    const event = {
      ...makeTarget({ name: "Transit", category: "planet" }),
      durationMin: 15,
      eventWindow: { id: "evt", start: "2026-12-04T20:00", end: "2026-12-04T20:20", note: "" },
    };
    const { blocks, unscheduled } = buildObservingAgenda([event], arrived, 15, "Africa/Algiers");
    expect(blocks.map(({ id }) => id)).toEqual(["setup"]);
    expect(unscheduled).toEqual([event]);
  });

  it("uses the frozen camera when photography is planned and reports a missing camera", () => {
    const target = { ...makeTarget({ name: "Orion", category: "nebula" }), technique: "photography" as const };
    const gear = createEquipmentConfig();
    gear.types = ["camera", "binoculars"];
    gear.camera.cameraModel = "EOS R";
    expect(gearAdvice(gear, target).title).toBe("EOS R");
    gear.types = ["binoculars"];
    expect(gearAdvice(gear, target).detail).toContain("No camera is listed");
  });
});
