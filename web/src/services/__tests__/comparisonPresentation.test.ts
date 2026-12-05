import { describe, expect, it } from "vitest";
import {
  formatComparisonMessage,
  formatComparisonStatus,
  siteRationale,
} from "../comparisonPresentation";

describe("comparison presentation", () => {
  it("separates hard failures from the ranking explanation and humanizes route codes", () => {
    const result = siteRationale(
      ["ROUTE_UNAVAILABLE"],
      [
        "Rejected before astronomy: ROUTE_UNAVAILABLE",
        "No high score can override a hard travel/access constraint",
      ],
    );

    expect(result.hardConstraints).toEqual([
      {
        title: "Route unavailable",
        detail:
          "A usable route could not be confirmed, so this site cannot be verified against the travel and access constraints.",
      },
    ]);
    expect(result.explanations).toEqual([
      "No high score can override a hard travel/access constraint",
    ]);
  });

  it("turns model states and known warning codes into readable labels", () => {
    expect(formatComparisonStatus("MODEL_UNAVAILABLE")).toBe("Model Unavailable");
    expect(formatComparisonStatus("RULE_BASED")).toBe("Rule-based");
    expect(formatComparisonMessage("DARKNESS_UNKNOWN")).toBe(
      "Baseline sky darkness is unknown for this site.",
    );
  });
});
