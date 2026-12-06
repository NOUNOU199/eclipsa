import type { ObservationRequest } from "../observation/types";

const MOCK_CONDITIONS = [
  { score: 94, bortle: 3, cloud: 12, moon: "Below the horizon", note: "Darkest sky in the sample, with a longer drive." },
  { score: 86, bortle: 4, cloud: 19, moon: "Low in the west", note: "A balance between travel time and sky darkness." },
  { score: 74, bortle: 5, cloud: 27, moon: "Above the horizon", note: "Shortest drive, with more light near the horizon." },
];

export function mockComparison(request: ObservationRequest) {
  const fixed = request.searchMode === "fixed_site" ? request.fixedSite : null;
  const areas = request.searchMode === "around_areas" ? request.areas : [];
  const fallback = ["Ridge overlook", "Open plateau", "Foothill clearing"];
  const maxTravel = request.maxTravelMinutesOneWay ?? 90;
  const candidateCount = fixed ? 1 : Math.max(fallback.length, areas.length);

  return Array.from({ length: candidateCount }, (_, index) => {
    const condition = MOCK_CONDITIONS[Math.min(index, MOCK_CONDITIONS.length - 1)];
    return {
      ...condition,
      id: fixed ? "fixed" : areas[index]?.id ?? `sample-${index + 1}`,
      name: fixed?.label ?? areas[index]?.label ?? fallback[index],
      note: fixed ? "Sample conditions for your chosen observation point." : condition.note,
      travelMinutes: Math.max(1, Math.round(maxTravel * [0.84, 0.58, 0.36][Math.min(index, 2)])),
    };
  });
}
