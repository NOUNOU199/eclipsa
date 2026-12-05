import type { ObservationRequest } from "./types";

/**
 * Freezes a request for comparison. The gear snapshot is a deep clone so later
 * edits to the draft equipment can never mutate the frozen comparison inputs.
 */
export function freezeRequest(
  request: ObservationRequest,
  now = new Date().toISOString()
): ObservationRequest {
  return {
    ...request,
    status: "frozen",
    frozenAt: now,
    updatedAt: now,
    gearSnapshot: JSON.parse(
      JSON.stringify(request.equipment)
    ) as ObservationRequest["equipment"],
    gearSnapshotAt: now,
  };
}
