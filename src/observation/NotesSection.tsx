import { useEffect, useRef } from "react";
import { useObservation } from "./ObservationContext";
import { SectionCard, InfoNote } from "./ui";
import { S, fill } from "./strings";

export function NotesSection() {
  const { request, update, readOnly } = useObservation();
  const textarea = useRef<HTMLTextAreaElement>(null);

  useEffect(() => {
    const node = textarea.current;
    if (!node) return;
    node.style.height = "auto";
    const line = 24;
    node.style.height = `${Math.min(8, Math.max(3, node.scrollHeight / line)) * line}px`;
  }, [request.notes]);

  return (
    <SectionCard
      id="notes"
      number={S.notes.number}
      title={S.notes.title}
      helper={S.notes.helper}
    >
      <div className="obs-field">
        <label className="obs-label" htmlFor="notes-input">
          {S.notes.title}
          <span className="obs-label__optional">Optional</span>
        </label>
        <textarea
          ref={textarea}
          id="notes-input"
          className="obs-input obs-textarea"
          rows={3}
          maxLength={1000}
          placeholder={S.notes.placeholder}
          value={request.notes}
          disabled={readOnly}
          onChange={(event) => update({ notes: event.target.value })}
        />
        <p className="obs-counter obs-tnum">
          {fill(S.notes.counter, { count: request.notes.length })}
        </p>
      </div>

      <div className="obs-inspiration">
        <p className="obs-eyebrow">{S.notes.inspiration}</p>
        <div className="obs-chipgroup">
          {S.notes.chips.map((chip) => (
            <button
              key={chip}
              type="button"
              className="obs-chip obs-chip--sm"
              disabled={readOnly}
              onClick={() => {
                const addition = request.notes.trim()
                  ? `${request.notes.trim()} ${chip}.`
                  : `${chip}.`;
                update({ notes: addition.slice(0, 1000) });
              }}
            >
              + {chip}
            </button>
          ))}
        </div>
      </div>

      <InfoNote tone="warning">{S.notes.warning}</InfoNote>
    </SectionCard>
  );
}
