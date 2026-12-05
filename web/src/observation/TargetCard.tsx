import { useState, type DragEvent } from "react";
import type { Target } from "./types";
import {
  CATEGORY_LABELS,
  PRIORITY_LABELS,
  TECHNIQUE_LABELS,
  createId,
  suggestedDuration,
} from "./defaults";
import { S } from "./strings";
import {
  CategoryIcon,
  ChevronDownIcon,
  GripIcon,
  MinusIcon,
  PlusIcon,
  TrashIcon,
} from "./Icons";
import { Segmented } from "./ui";

export function TargetCard({
  target,
  index,
  total,
  readOnly,
  onChange,
  onRemove,
  onMove,
  onDragStart,
  onDragOver,
  onDrop,
}: {
  target: Target;
  index: number;
  total: number;
  readOnly: boolean;
  onChange: (next: Target) => void;
  onRemove: () => void;
  onMove: (direction: -1 | 1) => void;
  onDragStart: (event: DragEvent<HTMLElement>) => void;
  onDragOver: (event: DragEvent<HTMLElement>) => void;
  onDrop: (event: DragEvent<HTMLElement>) => void;
}) {
  const [expanded, setExpanded] = useState(false);
  const event = target.eventWindow;
  const eventInvalid =
    Boolean(event) &&
    event!.start !== "" &&
    event!.end !== "" &&
    new Date(event!.end).getTime() <= new Date(event!.start).getTime();

  const setDuration = (value: number) => {
    const clamped = Math.max(5, Math.round(value / 5) * 5);
    onChange({ ...target, durationMin: clamped, durationIsDefault: false });
  };

  const resetDuration = () => {
    onChange({
      ...target,
      durationMin: suggestedDuration(target.category, target.technique),
      durationIsDefault: true,
    });
  };

  return (
    <li
      className={`obs-target obs-target--picked${expanded ? " is-expanded" : ""}`}
      draggable={!readOnly}
      onDragStart={onDragStart}
      onDragOver={onDragOver}
      onDrop={onDrop}
    >
      <div className="obs-target__head">
        <button
          type="button"
          className="obs-target__grip"
          aria-label={S.targets.dragHandle}
          tabIndex={-1}
        >
          <GripIcon size={16} />
        </button>
        <span className="obs-target__thumb" aria-hidden="true">
          <CategoryIcon category={target.category} size={20} />
        </span>
        <button
          type="button"
          className="obs-target__summary"
          aria-expanded={expanded}
          onClick={() => setExpanded((value) => !value)}
        >
          <span className="obs-target__name">
            {target.name || S.targets.customName}
            {target.catalogueId ? (
              <span className="obs-mono obs-target__id">
                {target.catalogueId}
              </span>
            ) : null}
          </span>
          <span className="obs-target__meta">
            <span className="obs-pill">{PRIORITY_LABELS[target.priority]}</span>
            <span className="obs-target__meta-item">
              {TECHNIQUE_LABELS[target.technique]}
            </span>
            <span className="obs-target__meta-item obs-tnum">
              {target.durationMin} min
            </span>
            {target.durationIsDefault ? (
              <span className="obs-tag">{S.misc.suggested}</span>
            ) : null}
            {event ? (
              <span className="obs-tag obs-tag--accent">
                {S.targets.timeSensitive}
              </span>
            ) : null}
          </span>
        </button>
        <div className="obs-target__actions">
          <button
            type="button"
            className="obs-icon-btn"
            aria-label={S.targets.moveUp}
            disabled={readOnly || index === 0}
            onClick={() => onMove(-1)}
          >
            <ChevronDownIcon className="is-flipped" size={16} />
          </button>
          <button
            type="button"
            className="obs-icon-btn"
            aria-label={S.targets.moveDown}
            disabled={readOnly || index === total - 1}
            onClick={() => onMove(1)}
          >
            <ChevronDownIcon size={16} />
          </button>
          <button
            type="button"
            className="obs-icon-btn obs-icon-btn--danger"
            aria-label={`Remove ${target.name || S.targets.customName}`}
            disabled={readOnly}
            onClick={onRemove}
          >
            <TrashIcon size={16} />
          </button>
        </div>
      </div>

      {expanded ? (
        <div className="obs-target__body">
          <div className="obs-field">
            <label className="obs-label" htmlFor={`target-name-${target.id}`}>
              {S.targets.name}
            </label>
            <input
              id={`target-name-${target.id}`}
              className="obs-input"
              type="text"
              value={target.name}
              disabled={readOnly}
              onChange={(event) =>
                onChange({ ...target, name: event.target.value, custom: true })
              }
            />
          </div>

          <div className="obs-field">
            <span className="obs-label">{S.targets.priority}</span>
            <Segmented
              label={S.targets.priority}
              name={`priority-${target.id}`}
              value={target.priority}
              disabled={readOnly}
              options={[
                { value: "must", label: S.targets.priorityOptions.must },
                {
                  value: "important",
                  label: S.targets.priorityOptions.important,
                },
                { value: "optional", label: S.targets.priorityOptions.optional },
              ]}
              onChange={(value) => onChange({ ...target, priority: value })}
            />
          </div>

          <div className="obs-field">
            <span className="obs-label">{S.targets.technique}</span>
            <Segmented
              label={S.targets.technique}
              name={`technique-${target.id}`}
              value={target.technique}
              disabled={readOnly}
              options={[
                { value: "visual", label: S.targets.techniqueOptions.visual },
                {
                  value: "photography",
                  label: S.targets.techniqueOptions.photography,
                },
                { value: "both", label: S.targets.techniqueOptions.both },
              ]}
              onChange={(value) =>
                onChange({
                  ...target,
                  technique: value,
                  durationMin: target.durationIsDefault
                    ? suggestedDuration(target.category, value)
                    : target.durationMin,
                })
              }
            />
          </div>

          <div className="obs-field">
            <label
              className="obs-label"
              htmlFor={`target-duration-${target.id}`}
            >
              {S.targets.duration}
              {target.durationIsDefault ? (
                <span className="obs-tag">{S.targets.durationSuggested}</span>
              ) : null}
            </label>
            <div className="obs-stepper">
              <button
                type="button"
                className="obs-stepper__btn"
                aria-label="Decrease time needed"
                disabled={readOnly}
                onClick={() => setDuration(target.durationMin - 5)}
              >
                <MinusIcon size={15} />
              </button>
              <input
                id={`target-duration-${target.id}`}
                className="obs-input obs-stepper__input obs-tnum"
                type="number"
                min={5}
                step={5}
                value={target.durationMin}
                disabled={readOnly}
                aria-invalid={target.durationMin < 5 || undefined}
                aria-describedby={
                  target.durationMin < 5
                    ? `target-duration-error-${target.id}`
                    : undefined
                }
                onChange={(event) =>
                  setDuration(Number(event.target.value) || 5)
                }
              />
              <button
                type="button"
                className="obs-stepper__btn"
                aria-label="Increase time needed"
                disabled={readOnly}
                onClick={() => setDuration(target.durationMin + 5)}
              >
                <PlusIcon size={15} />
              </button>
            </div>
            {target.durationMin < 5 ? (
              <p
                className="obs-error-text"
                id={`target-duration-error-${target.id}`}
              >
                {S.targets.durationInvalid}
              </p>
            ) : null}
            {!target.durationIsDefault ? (
              <button
                type="button"
                className="obs-text-button obs-text-button--small"
                onClick={resetDuration}
                disabled={readOnly}
              >
                {S.targets.resetDuration}
              </button>
            ) : null}
          </div>

          <div className="obs-target__event">
            <button
              type="button"
              className="obs-text-button obs-text-button--small"
              aria-expanded={Boolean(event)}
              onClick={() => {
                if (event) {
                  onChange({ ...target, eventWindow: undefined });
                } else {
                  onChange({
                    ...target,
                    eventWindow: {
                      id: createId("event"),
                      start: "",
                      end: "",
                      note: "",
                    },
                  });
                }
              }}
              disabled={readOnly}
            >
              {event ? S.targets.timeSensitive : `+ ${S.targets.timeSensitive}`}
            </button>

            {event ? (
              <div className="obs-event" id={`event-window-${target.id}`}>
                <div className="obs-event__grid">
                  <div className="obs-field">
                    <label
                      className="obs-label"
                      htmlFor={`event-start-${target.id}`}
                    >
                      {S.targets.eventStart}
                    </label>
                    <input
                      id={`event-start-${target.id}`}
                      className="obs-input obs-tnum"
                      type="datetime-local"
                      value={event.start}
                      disabled={readOnly}
                      onChange={(input) =>
                        onChange({
                          ...target,
                          eventWindow: {
                            ...event,
                            start: input.target.value,
                          },
                        })
                      }
                    />
                  </div>
                  <div className="obs-field">
                    <label
                      className="obs-label"
                      htmlFor={`event-end-${target.id}`}
                    >
                      {S.targets.eventEnd}
                    </label>
                    <input
                      id={`event-end-${target.id}`}
                      className="obs-input obs-tnum"
                      type="datetime-local"
                      value={event.end}
                      aria-invalid={eventInvalid || undefined}
                      disabled={readOnly}
                      onChange={(input) =>
                        onChange({
                          ...target,
                          eventWindow: {
                            ...event,
                            end: input.target.value,
                          },
                        })
                      }
                    />
                  </div>
                </div>
                <div className="obs-field">
                  <label
                    className="obs-label"
                    htmlFor={`event-note-${target.id}`}
                  >
                    {S.targets.eventNote}
                  </label>
                  <input
                    id={`event-note-${target.id}`}
                    className="obs-input"
                    type="text"
                    placeholder={S.targets.eventNotePlaceholder}
                    value={event.note}
                    disabled={readOnly}
                    onChange={(input) =>
                      onChange({
                        ...target,
                        eventWindow: { ...event, note: input.target.value },
                      })
                    }
                  />
                </div>
                {eventInvalid ? (
                  <p className="obs-error-text" role="alert">
                    {S.targets.eventInvalid}
                  </p>
                ) : null}
              </div>
            ) : null}
          </div>
          <p className="obs-target__category">
            {CATEGORY_LABELS[target.category]}
          </p>
        </div>
      ) : null}
    </li>
  );
}
