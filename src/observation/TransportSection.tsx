import { useObservation } from "./ObservationContext";
import { SectionCard, InfoNote, Field, Segmented } from "./ui";
import { FEATURE_DETAILED_TRANSPORT } from "../config/features";
import type { ParkingPref } from "./types";
import { S } from "./strings";

export function TransportSection() {
  const { request, update, readOnly } = useObservation();
  const transport = request.transport;

  const patch = (value: Partial<typeof transport>) => {
    update({ transport: { ...transport, ...value } });
  };

  return (
    <SectionCard
      id="transport"
      number={S.transport.number}
      title={S.transport.title}
      helper={S.transport.helper}
    >
      <div className="obs-transport">
        <Field label={S.transport.modeLabel}>
          <Segmented
            label={S.transport.modeLabel}
            name="transport-mode"
            value={transport.mode}
            disabled={readOnly}
            options={[
              { value: "car", label: S.transport.modes.car },
              { value: "walking", label: S.transport.modes.walking },
              { value: "other", label: S.transport.modes.other },
            ]}
            onChange={(value) => patch({ mode: value })}
          />
        </Field>

        {transport.mode === "other" ? (
          <Field
            label={S.transport.otherPlaceholder}
            htmlFor="transport-other"
          >
            <input
              id="transport-other"
              className="obs-input"
              type="text"
              value={transport.otherText}
              disabled={readOnly}
              onChange={(event) => patch({ otherText: event.target.value })}
            />
          </Field>
        ) : null}

        {transport.mode === "car" ? (
          <Field label={S.transport.parkingLabel}>
            <Segmented<Exclude<ParkingPref, null>>
              label={S.transport.parkingLabel}
              name="parking"
              value={transport.parking}
              disabled={readOnly}
              options={[
                { value: "required", label: S.transport.parking.required },
                { value: "preferred", label: S.transport.parking.preferred },
                { value: "not_needed", label: S.transport.parking.not_needed },
              ]}
              onChange={(value) => patch({ parking: value })}
            />
            <p className="obs-hint">Parking is suggested for car trips.</p>
          </Field>
        ) : null}

        {transport.mode === "walking" ? (
          <p className="obs-hint">{S.transport.parkingAuto}</p>
        ) : null}

        {FEATURE_DETAILED_TRANSPORT ? (
          <>
            <Field label={S.transport.walkLabel} htmlFor="walking-distance">
              <div className="obs-chipgroup" role="radiogroup" aria-label={S.transport.walkLabel}>
                {(
                  [
                    "short",
                    "1km",
                    "3km",
                    "no_limit",
                    "unknown",
                  ] as const
                ).map((value) => (
                  <button
                    key={value}
                    type="button"
                    role="radio"
                    aria-checked={transport.walkLimit === value}
                    className={`obs-chip${
                      transport.walkLimit === value ? " is-selected" : ""
                    }`}
                    disabled={readOnly}
                    onClick={() => patch({ walkLimit: value })}
                  >
                    {S.transport.walk[value]}
                  </button>
                ))}
              </div>
              {transport.mode === "walking" && !transport.walkLimit ? (
                <p className="obs-hint">{S.transport.walkRequired}</p>
              ) : null}
            </Field>

            <div className="obs-two-col">
              <Field label={S.transport.accessLabel}>
                <select
                  className="obs-input"
                  value={transport.accessPref ?? ""}
                  disabled={readOnly}
                  onChange={(event) =>
                    patch({
                      accessPref:
                        (event.target.value as typeof transport.accessPref) ||
                        null,
                    })
                  }
                >
                  <option value="">—</option>
                  <option value="easy">{S.transport.access.easy}</option>
                  <option value="avoid_difficult_roads">
                    {S.transport.access.avoid_difficult_roads}
                  </option>
                  <option value="none">{S.transport.access.none}</option>
                </select>
              </Field>

              <Field label={S.transport.routeLabel}>
                <select
                  className="obs-input"
                  value={transport.routePref ?? ""}
                  disabled={readOnly}
                  onChange={(event) =>
                    patch({
                      routePref:
                        (event.target.value as typeof transport.routePref) ||
                        null,
                    })
                  }
                >
                  <option value="">—</option>
                  <option value="fastest">{S.transport.route.fastest}</option>
                  <option value="avoid_difficult_roads">
                    {S.transport.route.avoid_difficult_roads}
                  </option>
                  <option value="none">{S.transport.route.none}</option>
                </select>
              </Field>
            </div>
            <p className="obs-hint">{S.transport.distinction}</p>
          </>
        ) : null}
      </div>
      <InfoNote>{S.transport.unknownNote}</InfoNote>
    </SectionCard>
  );
}
