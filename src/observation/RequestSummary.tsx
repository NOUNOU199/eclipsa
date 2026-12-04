import type { ReactNode } from "react";
import { useObservation } from "./ObservationContext";
import type { SectionId } from "./types";
import { S, fill } from "./strings";
import { PRIORITY_LABELS, TECHNIQUE_LABELS } from "./defaults";
import { budgetLine, collectUnknowns, timeZoneLabel } from "./derive";
import {
  crossesMidnight,
  formatDateChip,
  formatMinutes,
} from "./time";
import { goToField } from "./focus";
import { ArrowRightIcon, InfoIcon } from "./Icons";

const SEARCH_MODE_LABELS = {
  around_areas: S.locations.modeAround,
  anywhere_within_travel_limit: S.locations.modeAnywhere,
  fixed_site: S.locations.modeFixed,
};

const TRANSPORT_LABELS = {
  car: S.transport.modes.car,
  walking: S.transport.modes.walking,
  other: S.transport.modes.other,
};

const EQUIPMENT_LABELS = {
  naked_eye: S.equipment.types.naked_eye,
  binoculars: S.equipment.types.binoculars,
  telescope: S.equipment.types.telescope,
  camera: S.equipment.types.camera,
  telescope_camera: S.equipment.types.telescope_camera,
  other: S.equipment.types.other,
};

function SummaryRow({
  label,
  section,
  field,
  onNavigate,
  children,
}: {
  label: string;
  section: SectionId;
  field?: string;
  onNavigate?: (section: SectionId) => void;
  children: ReactNode;
}) {
  return (
    <div className="obs-summary-row">
      <div className="obs-summary-row__head">
        <span className="obs-summary-row__label">{label}</span>
        <button
          type="button"
          className="obs-summary-row__edit"
          onClick={() => {
            onNavigate?.(section);
            goToField(section, field);
          }}
        >
          {S.review.edit}
        </button>
      </div>
      <div className="obs-summary-row__value">{children}</div>
    </div>
  );
}

export function RequestSummary({
  compact = false,
  onNavigate,
}: {
  compact?: boolean;
  onNavigate?: (section: SectionId) => void;
}) {
  const { request } = useObservation();
  const unknowns = collectUnknowns(request);
  const cross = crossesMidnight(
    request.earliestDeparture,
    request.latestReturnHome
  );
  const transportParts = [
    request.transport.mode ? TRANSPORT_LABELS[request.transport.mode] : null,
    request.transport.mode === "car" && request.transport.parking
      ? `Parking: ${request.transport.parking.replace(/_/g, " ")}`
      : null,
    request.transport.walkLimit
      ? `Walk: ${S.transport.walk[request.transport.walkLimit]}`
      : null,
    request.transport.accessPref && request.transport.accessPref !== "none"
      ? request.transport.accessPref.replace(/_/g, " ")
      : null,
    request.transport.routePref && request.transport.routePref !== "none"
      ? request.transport.routePref.replace(/_/g, " ")
      : null,
  ].filter(Boolean);

  return (
    <div className={`obs-summary${compact ? " obs-summary--compact" : ""}`}>
      <SummaryRow label={S.review.targets} section="targets" field="target-search" onNavigate={onNavigate}>
        {request.targets.length === 0 && !request.beginnerGoalConfirmed ? (
          <span className="obs-summary-empty">{S.review.none}</span>
        ) : (
          <ul className="obs-summary-targets">
            {request.beginnerGoalConfirmed && request.beginnerGoal ? (
              <li className="obs-summary-goal">
                Beginner goal: {request.beginnerGoal.replace(/_/g, " ")}
              </li>
            ) : null}
            {request.targets.map((target) => (
              <li key={target.id}>
                <span className="obs-summary-target__name">
                  {target.name}
                  {target.catalogueId ? (
                    <span className="obs-mono">{target.catalogueId}</span>
                  ) : null}
                </span>
                <span className="obs-summary-target__meta">
                  <span className={`obs-priority-dot obs-priority-dot--${target.priority}`} />
                  {PRIORITY_LABELS[target.priority]} ·{" "}
                  {TECHNIQUE_LABELS[target.technique]} ·{" "}
                  <span className="obs-tnum">{target.durationMin} min</span>
                  {target.eventWindow ? (
                    <span className="obs-tag obs-tag--accent">
                      Time-sensitive
                    </span>
                  ) : null}
                </span>
              </li>
            ))}
          </ul>
        )}
      </SummaryRow>

      <SummaryRow label={S.review.dates} section="dates" field="dates-calendar" onNavigate={onNavigate}>
        {request.dates.length === 0 ? (
          <span className="obs-summary-empty">{S.review.none}</span>
        ) : (
          <div className="obs-summary-chips">
            {[...request.dates].sort().map((date) => (
              <span key={date} className="obs-mini-chip obs-tnum">
                {formatDateChip(date)}
              </span>
            ))}
          </div>
        )}
        <p className="obs-summary-note">{timeZoneLabel(request)}</p>
      </SummaryRow>

      <SummaryRow label={S.review.timeWindow} section="dates" field="departure-time" onNavigate={onNavigate}>
        {request.earliestDeparture && request.latestReturnHome ? (
          <span className="obs-tnum">
            {request.earliestDeparture} → {request.latestReturnHome}
            {cross ? (
              <span className="obs-tag obs-tag--accent">
                {S.dates.nextDay}
              </span>
            ) : null}
          </span>
        ) : (
          <span className="obs-summary-empty">{S.review.none}</span>
        )}
      </SummaryRow>

      <SummaryRow label={S.review.start} section="locations" field="start-location" onNavigate={onNavigate}>
        {request.start ? (
          <span>
            {request.start.label}
            <span className="obs-summary-note obs-mono">
              {request.start.lat.toFixed(4)}, {request.start.lng.toFixed(4)}
            </span>
          </span>
        ) : (
          <span className="obs-summary-empty">{S.review.none}</span>
        )}
      </SummaryRow>

      <SummaryRow label={S.review.areas} section="locations" field="areas-list" onNavigate={onNavigate}>
        <p className="obs-summary-note">
          {SEARCH_MODE_LABELS[request.searchMode]}
        </p>
        {request.searchMode === "fixed_site" ? (
          request.fixedSite ? (
            <span>{request.fixedSite.label}</span>
          ) : (
            <span className="obs-summary-empty">{S.review.none}</span>
          )
        ) : request.areas.length === 0 ? (
          <span className="obs-summary-empty">{S.review.none}</span>
        ) : (
          <ul className="obs-summary-areas">
            {request.areas.map((area, index) => (
              <li key={area.id}>
                <span className="obs-tnum">{index + 1}.</span> {area.label}
                <span className="obs-summary-note obs-tnum">
                  {area.radiusKm} km
                </span>
              </li>
            ))}
          </ul>
        )}
      </SummaryRow>

      <SummaryRow label={S.review.travel} section="locations" field="max-travel" onNavigate={onNavigate}>
        {request.maxTravelMinutesOneWay === null ? (
          <span className="obs-summary-empty">{S.review.none}</span>
        ) : (
          <span className="obs-tnum">
            {formatMinutes(request.maxTravelMinutesOneWay)} one-way
          </span>
        )}
      </SummaryRow>

      <SummaryRow label={S.review.transport} section="transport" field="transport-mode" onNavigate={onNavigate}>
        {transportParts.length === 0 ? (
          <span className="obs-summary-empty">{S.review.none}</span>
        ) : (
          <span>{transportParts.join(" · ")}</span>
        )}
      </SummaryRow>

      <SummaryRow label={S.review.equipment} section="equipment" field="equipment-type" onNavigate={onNavigate}>
        {request.equipment.type ? (
          <span>
            {EQUIPMENT_LABELS[request.equipment.type]}
            {request.equipment.telescope.mount ? (
              <span className="obs-summary-note">
                Mount: {request.equipment.telescope.mount.replace(/_/g, " ")}
              </span>
            ) : null}
            <span className="obs-summary-note obs-tnum">
              Setup {request.equipment.setupTimeMin} min
            </span>
            {request.equipment.accessories.length > 0 ? (
              <span className="obs-summary-note">
                {request.equipment.accessories.join(", ")}
              </span>
            ) : null}
          </span>
        ) : (
          <span className="obs-summary-empty">{S.review.none}</span>
        )}
      </SummaryRow>

      <SummaryRow label={S.notes.title} section="notes" field="notes-input" onNavigate={onNavigate}>
        {request.notes.trim() ? (
          <span>{request.notes}</span>
        ) : (
          <span className="obs-summary-empty">{S.review.none}</span>
        )}
      </SummaryRow>

      <div className="obs-summary-row">
        <div className="obs-summary-row__head">
          <span className="obs-summary-row__label">{S.review.unknowns}</span>
        </div>
        {unknowns.length === 0 ? (
          <p className="obs-summary-note">{S.review.none}</p>
        ) : (
          <ul className="obs-unknown-list">
            {unknowns.map((entry) => (
              <li key={entry.path}>
                <InfoIcon size={13} />
                <span>
                  {entry.label}
                  <span className="obs-summary-note">
                    {S.review.unknownImpact}
                  </span>
                </span>
              </li>
            ))}
          </ul>
        )}
      </div>

      <div className="obs-summary-budget">
        <span className="obs-eyebrow">{S.review.budget}</span>
        <p className="obs-tnum">{budgetLine(request)}</p>
        <p className="obs-summary-note">{S.review.budgetEstimate}</p>
      </div>

      {request.status === "frozen" ? (
        <p className="obs-summary-note">
          {fill(S.actions.frozenBanner, {
            date: request.frozenAt
              ? new Intl.DateTimeFormat(undefined, {
                  dateStyle: "medium",
                  timeStyle: "short",
                }).format(new Date(request.frozenAt))
              : "",
          })}
        </p>
      ) : null}

      {compact ? (
        <button
          type="button"
          className="obs-summary-row__edit obs-summary-jump"
          onClick={() => {
            onNavigate?.("review");
            goToField("review");
          }}
        >
          Full review <ArrowRightIcon size={13} />
        </button>
      ) : null}
    </div>
  );
}

