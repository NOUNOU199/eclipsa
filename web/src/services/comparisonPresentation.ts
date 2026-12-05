export type HardConstraint = {
  title: string;
  detail: string;
};

const WARNING_COPY: Record<string, string> = {
  PROVISIONAL_ACCESS_OR_HOURS:
    "Site access or opening hours are provisional and need confirmation.",
  WEATHER_UNAVAILABLE: "Weather evidence was unavailable for this comparison.",
  DARKNESS_UNKNOWN: "Baseline sky darkness is unknown for this site.",
  ROUTE_UNAVAILABLE:
    "A usable route could not be confirmed, so travel and access feasibility remain unknown.",
  NO_FEASIBLE_PLAN:
    "No site met the feasibility constraints for this observing plan.",
};

const HARD_FAILURE_COPY: Record<string, HardConstraint> = {
  ROUTE_UNAVAILABLE: {
    title: "Route unavailable",
    detail:
      "A usable route could not be confirmed, so this site cannot be verified against the travel and access constraints.",
  },
};

function titleCaseCode(value: string): string {
  return value
    .toLowerCase()
    .split("_")
    .map((word) => word.charAt(0).toUpperCase() + word.slice(1))
    .join(" ");
}

function lowerCaseCode(value: string): string {
  return value.toLowerCase().replaceAll("_", " ");
}

export function formatComparisonStatus(value: string): string {
  if (value === "RULE_BASED") return "Rule-based";
  return titleCaseCode(value);
}

export function formatComparisonMessage(value: string): string {
  const knownWarning = WARNING_COPY[value];
  if (knownWarning) return knownWarning;
  return value.replace(/\b[A-Z][A-Z0-9]*(?:_[A-Z0-9]+)*\b/g, (code) =>
    lowerCaseCode(code),
  );
}

export function siteRationale(
  hardFailures: readonly string[],
  explanations: readonly string[],
): { hardConstraints: HardConstraint[]; explanations: string[] } {
  const uniqueFailures = [...new Set(hardFailures)];
  return {
    hardConstraints: uniqueFailures.map(
      (code) =>
        HARD_FAILURE_COPY[code] ?? {
          title: titleCaseCode(code),
          detail: "The recommendation engine marked this as a blocking constraint.",
        },
    ),
    explanations: explanations
      .filter((line) => !uniqueFailures.some((code) => line.includes(code)))
      .map(formatComparisonMessage),
  };
}
