import { useEffect, useState } from "react";
import { useObservation } from "./ObservationContext";
import { SectionCard, InfoNote } from "./ui";
import { MultiDateCalendar } from "./MultiDateCalendar";
import { createId } from "./defaults";
import type { Target } from "./types";
import { S, fill } from "./strings";
import {
  CalendarIcon,
  ClockIcon,
  PlusIcon,
  TrashIcon,
} from "./Icons";
import {
  crossesMidnight,
  formatDateChip,
  formatDateLong,
  formatMinutes,
  formatZoneOffset,
  toggleSelectedDate,
  windowMinutes,
} from "./time";

export function DatesSection() {
  const { request, update, readOnly, notify } = useObservation();
  const [eventOpen, setEventOpen] = useState(false);
  const [eventTarget, setEventTarget] = useState("");
  const [eventStart, setEventStart] = useState("");
  const [eventEnd, setEventEnd] = useState("");
  const [eventNote, setEventNote] = useState("");

  const selectedDates = [...request.dates].sort();
  const cross = crossesMidnight(
    request.earliestDeparture,
    request.latestReturnHome
  );
  const windowLength = windowMinutes(
    request.earliestDeparture,
    request.latestReturnHome
  );

  const availableTargets = request.targets.filter(
    (target) => !target.eventWindow
  );

  useEffect(() => {
    if (!eventTarget && availableTargets[0]) {
      setEventTarget(availableTargets[0].id);
    }
  }, [availableTargets, eventTarget]);

  const toggleDate = (iso: string) => {
    update({ dates: toggleSelectedDate(request.dates, iso) });
  };

  const changeTarget = (id: string, patch: Partial<Target>) => {
    update({
      targets: request.targets.map((target) =>
        target.id === id ? { ...target, ...patch } : target
      ),
    });
  };

  const addEvent = () => {
    if (!eventTarget || !eventStart || !eventEnd) return;
    const target = request.targets.find((item) => item.id === eventTarget);
    if (!target) return;
    changeTarget(eventTarget, {
      eventWindow: {
        id: createId("event"),
        start: eventStart,
        end: eventEnd,
        note: eventNote,
      },
    });
    setEventOpen(false);
    setEventStart("");
    setEventEnd("");
    setEventNote("");
    notify({ message: "Time-sensitive event added" });
  };

  const zonedLabel = request.start
    ? fill(S.dates.timeZone, {
        zone: request.start.timeZone,
        offset: formatZoneOffset(request.start.timeZone).replace("UTC", ""),
      })
    : S.dates.timeZoneUnknown;

  return (
    <SectionCard
      id="dates"
      number={S.dates.number}
      title={S.dates.title}
      helper={S.dates.helper}
    >
      <div className="obs-dates">
        <section
          className="obs-dates-panel"
          aria-labelledby="dates-nights-title"
        >
          <header className="obs-dates-panel__head">
            <h3 className="obs-subtitle" id="dates-nights-title">
              <CalendarIcon size={16} />
              {S.dates.nightsTitle}
            </h3>
          </header>

          <div className="obs-dates__calendar" id="dates-calendar" tabIndex={-1}>
            <MultiDateCalendar
              selected={request.dates}
              onToggle={toggleDate}
              readOnly={readOnly}
            />
            <div className="obs-dates__selected">
              <div className="obs-dates__selected-head">
                <h3 className="obs-subtitle">
                  <CalendarIcon size={16} />
                  {selectedDates.length === 1
                    ? S.dates.countOne
                    : fill(S.dates.countMany, {
                        count: selectedDates.length,
                      })}
                </h3>
                {selectedDates.length > 0 ? (
                  <button
                    type="button"
                    className="obs-text-button obs-text-button--small"
                    disabled={readOnly}
                    onClick={() => update({ dates: [] })}
                  >
                    {S.dates.clearAll}
                  </button>
                ) : null}
              </div>
              {selectedDates.length === 0 ? (
                <p className="obs-hint">{S.dates.empty}</p>
              ) : (
                <ul className="obs-date-chips">
                  {selectedDates.map((date) => (
                    <li key={date}>
                      <button
                        type="button"
                        className="obs-date-chip"
                        aria-label={fill(S.dates.removeDate, {
                          date: formatDateLong(date),
                        })}
                        disabled={readOnly}
                        onClick={() => toggleDate(date)}
                      >
                        <span>{formatDateChip(date)}</span>
                        <span aria-hidden="true">×</span>
                      </button>
                    </li>
                  ))}
                </ul>
              )}
            </div>
          </div>
        </section>

        <section
          className="obs-dates-panel"
          aria-labelledby="dates-window-title"
        >
          <header className="obs-dates-panel__head">
            <h3 className="obs-subtitle" id="dates-window-title">
              <ClockIcon size={16} />
              {S.dates.windowTitle}
            </h3>
          </header>

          <div className="obs-dates__times">
            <div className="obs-timezone-chip" role="status">
              <ClockIcon size={14} />
              {zonedLabel}
            </div>

            <div className="obs-time-grid">
              <div className="obs-field">
                <label className="obs-label" htmlFor="departure-time">
                  {S.dates.departure}
                </label>
                <input
                  id="departure-time"
                  type="time"
                  className="obs-input obs-tnum"
                  value={request.earliestDeparture ?? ""}
                  disabled={readOnly}
                  onChange={(event) =>
                    update({
                      earliestDeparture: event.target.value
                        ? event.target.value
                        : null,
                    })
                  }
                />
              </div>
              <div className="obs-field">
                <label className="obs-label" htmlFor="return-time">
                  {S.dates.return}
                  {cross ? (
                    <span className="obs-tag obs-tag--accent">
                      {S.dates.nextDay}
                    </span>
                  ) : null}
                </label>
                <input
                  id="return-time"
                  type="time"
                  className="obs-input obs-tnum"
                  value={request.latestReturnHome ?? ""}
                  disabled={readOnly}
                  onChange={(event) =>
                    update({
                      latestReturnHome: event.target.value
                        ? event.target.value
                        : null,
                    })
                  }
                />
                <p className="obs-hint">{S.dates.returnHelper}</p>
              </div>
            </div>

            {windowLength !== null ? (
              <p className="obs-window-summary">
                <span>{S.dates.windowLabel}</span>
                <strong className="obs-tnum">
                  {formatMinutes(windowLength)}
                </strong>
              </p>
            ) : null}

            {cross &&
            request.earliestDeparture &&
            request.latestReturnHome &&
            selectedDates[0] ? (
              <p className="obs-cross-day obs-tnum">
                {formatDateLong(selectedDates[0])}{" "}
                {request.earliestDeparture} →{" "}
                {formatDateLong(
                  (() => {
                    const date = new Date(
                      `${selectedDates[0]}T00:00:00`
                    );
                    date.setDate(date.getDate() + 1);
                    const year = date.getFullYear();
                    const month = String(date.getMonth() + 1).padStart(2, "0");
                    const day = String(date.getDate()).padStart(2, "0");
                    return `${year}-${month}-${day}`;
                  })()
                )}{" "}
                {request.latestReturnHome}
              </p>
            ) : null}
          </div>
        </section>
      </div>

      <section
        className="obs-dates-panel obs-dates-panel--full obs-events"
        aria-labelledby="dates-events-title"
      >
        <div className="obs-subblock__head">
          <h3 className="obs-subtitle" id="dates-events-title">
            {S.dates.eventsTitle}
          </h3>
          <button
            type="button"
            className="obs-text-button obs-text-button--small"
            aria-expanded={eventOpen}
            disabled={readOnly || availableTargets.length === 0}
            onClick={() => setEventOpen((value) => !value)}
          >
            <PlusIcon size={14} />
            {S.dates.addEvent}
          </button>
        </div>
        <p className="obs-hint">{S.dates.eventsNote}</p>

        {eventOpen ? (
          <div className="obs-event-editor">
            <div className="obs-field">
              <label className="obs-label" htmlFor="event-target">
                {S.dates.relatedTarget}
              </label>
              <select
                id="event-target"
                className="obs-input"
                value={eventTarget}
                onChange={(event) => setEventTarget(event.target.value)}
              >
                {availableTargets.map((target) => (
                  <option key={target.id} value={target.id}>
                    {target.name}
                  </option>
                ))}
              </select>
            </div>
            <div className="obs-time-grid">
              <div className="obs-field">
                <label className="obs-label" htmlFor="event-start">
                  {S.dates.eventStart}
                </label>
                <input
                  id="event-start"
                  type="datetime-local"
                  className="obs-input obs-tnum"
                  value={eventStart}
                  onChange={(event) => setEventStart(event.target.value)}
                />
              </div>
              <div className="obs-field">
                <label className="obs-label" htmlFor="event-end">
                  {S.dates.eventEnd}
                </label>
                <input
                  id="event-end"
                  type="datetime-local"
                  className="obs-input obs-tnum"
                  value={eventEnd}
                  onChange={(event) => setEventEnd(event.target.value)}
                />
              </div>
            </div>
            <div className="obs-field">
              <label className="obs-label" htmlFor="event-note">
                {S.dates.eventNote}
              </label>
              <input
                id="event-note"
                className="obs-input"
                value={eventNote}
                onChange={(event) => setEventNote(event.target.value)}
              />
            </div>
            <button
              type="button"
              className="obs-btn obs-btn--light obs-btn--sm"
              disabled={
                !eventTarget ||
                !eventStart ||
                !eventEnd ||
                new Date(eventEnd).getTime() <= new Date(eventStart).getTime()
              }
              onClick={addEvent}
            >
              {S.misc.add}
            </button>
            {eventStart &&
            eventEnd &&
            new Date(eventEnd).getTime() <=
              new Date(eventStart).getTime() ? (
              <p className="obs-error-text" role="alert">
                {S.dates.eventInvalid}
              </p>
            ) : null}
          </div>
        ) : null}

        <ul className="obs-event-list">
          {request.targets
            .filter((target) => target.eventWindow)
            .map((target) => {
              const window = target.eventWindow!;
              const invalid =
                window.start &&
                window.end &&
                new Date(window.end).getTime() <=
                  new Date(window.start).getTime();
              const offDate =
                window.start &&
                !request.dates.includes(window.start.slice(0, 10));
              return (
                <li key={target.id} className="obs-event-row">
                  <div className="obs-event-row__head">
                    <ClockIcon size={15} />
                    <strong>{target.name}</strong>
                    <button
                      type="button"
                      className="obs-icon-btn obs-icon-btn--danger"
                      aria-label={S.dates.removeEvent}
                      disabled={readOnly}
                      onClick={() =>
                        changeTarget(target.id, {
                          eventWindow: undefined,
                        })
                      }
                    >
                      <TrashIcon size={14} />
                    </button>
                  </div>
                  <div className="obs-time-grid">
                    <div className="obs-field">
                      <label
                        className="obs-label"
                        htmlFor={`event-window-start-${target.id}`}
                      >
                        {S.dates.eventStart}
                      </label>
                      <input
                        id={`event-window-start-${target.id}`}
                        type="datetime-local"
                        className="obs-input obs-tnum"
                        value={window.start}
                        disabled={readOnly}
                        onChange={(event) =>
                          changeTarget(target.id, {
                            eventWindow: {
                              ...window,
                              start: event.target.value,
                            },
                          })
                        }
                      />
                    </div>
                    <div className="obs-field">
                      <label
                        className="obs-label"
                        htmlFor={`event-window-end-${target.id}`}
                      >
                        {S.dates.eventEnd}
                      </label>
                      <input
                        id={`event-window-end-${target.id}`}
                        type="datetime-local"
                        className="obs-input obs-tnum"
                        value={window.end}
                        disabled={readOnly}
                        onChange={(event) =>
                          changeTarget(target.id, {
                            eventWindow: {
                              ...window,
                              end: event.target.value,
                            },
                          })
                        }
                      />
                    </div>
                  </div>
                  <div className="obs-field">
                    <label
                      className="obs-label"
                      htmlFor={`event-window-note-${target.id}`}
                    >
                      {S.dates.eventNote}
                    </label>
                    <input
                      id={`event-window-note-${target.id}`}
                      className="obs-input"
                      value={window.note}
                      disabled={readOnly}
                      onChange={(event) =>
                        changeTarget(target.id, {
                          eventWindow: {
                            ...window,
                            note: event.target.value,
                          },
                        })
                      }
                    />
                  </div>
                  {invalid ? (
                    <p className="obs-error-text" role="alert">
                      {S.dates.eventInvalid}
                    </p>
                  ) : null}
                  {offDate ? (
                    <p className="obs-warning-text" role="status">
                      {S.dates.eventOffDate}
                    </p>
                  ) : null}
                </li>
              );
            })}
        </ul>
      </section>

      <InfoNote>{S.review.zoneNote}</InfoNote>
    </SectionCard>
  );
}
