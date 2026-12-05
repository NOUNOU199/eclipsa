import { useEffect, useState } from "react";
import { catalogueService } from "../services/catalogueService";
import { FEATURE_BEGINNER_GOALS } from "../config/features";
import type {
  BeginnerGoal,
  CatalogueObject,
} from "./types";
import { GOAL_LABELS } from "./defaults";
import { S, fill } from "./strings";
import { CategoryIcon, CheckIcon, ChevronDownIcon } from "./Icons";

const GOALS: BeginnerGoal[] = [
  "planets",
  "galaxies",
  "nebulae",
  "clusters",
  "naked_eye_bright",
];

const GOAL_ICONS: Record<BeginnerGoal, "planet" | "galaxy" | "nebula" | "cluster" | "star"> = {
  planets: "planet",
  galaxies: "galaxy",
  nebulae: "nebula",
  clusters: "cluster",
  naked_eye_bright: "star",
};

export function BeginnerPanel({
  goal,
  confirmed,
  isAdded,
  onConfirm,
}: {
  goal: BeginnerGoal | null;
  confirmed: boolean;
  isAdded: (object: CatalogueObject) => boolean;
  onConfirm: (goal: BeginnerGoal, objects: CatalogueObject[]) => void;
}) {
  const [open, setOpen] = useState(false);
  const [selectedGoal, setSelectedGoal] = useState<BeginnerGoal | null>(goal);
  const [suggestions, setSuggestions] = useState<CatalogueObject[]>([]);
  const [checked, setChecked] = useState<Set<string>>(new Set());

  useEffect(() => {
    if (!selectedGoal) {
      setSuggestions([]);
      return;
    }
    let active = true;
    catalogueService.suggestForGoal(selectedGoal).then((objects) => {
      if (active) setSuggestions(objects);
    });
    return () => {
      active = false;
    };
  }, [selectedGoal]);

  if (!FEATURE_BEGINNER_GOALS) return null;

  return (
    <div className="obs-beginner">
      <button
        type="button"
        className="obs-text-button"
        aria-expanded={open}
        aria-controls="beginner-panel"
        onClick={() => setOpen((value) => !value)}
      >
        <span>{S.targets.beginnerToggle}</span>
        <ChevronDownIcon
          className={`obs-text-button__chevron${open ? " is-open" : ""}`}
          size={15}
        />
      </button>

      {open ? (
        <div className="obs-beginner__panel" id="beginner-panel">
          <p className="obs-beginner__title">{S.targets.beginnerTitle}</p>
          <div
            className="obs-goal-grid"
            role="radiogroup"
            aria-label={S.targets.beginnerTitle}
          >
            {GOALS.map((value) => (
              <button
                key={value}
                type="button"
                role="radio"
                aria-checked={selectedGoal === value}
                className={`obs-goal${
                  selectedGoal === value ? " is-selected" : ""
                }`}
                onClick={() => {
                  setSelectedGoal(value);
                  setChecked(new Set());
                }}
              >
                <CategoryIcon category={GOAL_ICONS[value]} size={20} />
                <span>{GOAL_LABELS[value]}</span>
              </button>
            ))}
          </div>

          {selectedGoal ? (
            <div className="obs-beginner__suggestions">
              <p className="obs-eyebrow">Suggested objects</p>
              <div className="obs-suggest-list">
                {suggestions.map((object) => {
                  const added = isAdded(object);
                  const isChecked = checked.has(object.id) || added;
                  return (
                    <label
                      key={object.id}
                      className={`obs-suggest-card${
                        isChecked ? " is-checked" : ""
                      }${added ? " is-added" : ""}`}
                    >
                      <input
                        type="checkbox"
                        checked={isChecked}
                        disabled={added}
                        onChange={() => {
                          setChecked((current) => {
                            const next = new Set(current);
                            if (next.has(object.id)) next.delete(object.id);
                            else next.add(object.id);
                            return next;
                          });
                        }}
                      />
                      <span className="obs-suggest-card__check" aria-hidden="true">
                        {isChecked ? <CheckIcon size={13} /> : null}
                      </span>
                      <span className="obs-suggest-card__thumb" aria-hidden="true">
                        <CategoryIcon category={object.category} size={17} />
                      </span>
                      <span className="obs-suggest-card__body">
                        <span>{object.name}</span>
                        <span className="obs-suggest-card__desc">
                          {object.description}
                        </span>
                      </span>
                      {added ? (
                        <span className="obs-pill obs-pill--muted">
                          {S.targets.added}
                        </span>
                      ) : null}
                    </label>
                  );
                })}
              </div>
              <div className="obs-beginner__actions">
                <button
                  type="button"
                  className="obs-btn obs-btn--light obs-btn--sm"
                  onClick={() => {
                    const objects = suggestions.filter((object) =>
                      checked.has(object.id)
                    );
                    onConfirm(selectedGoal, objects);
                    setChecked(new Set());
                  }}
                >
                  {S.targets.addSelected}
                </button>
                {confirmed && goal ? (
                  <span className="obs-beginner__confirmed">
                    <CheckIcon size={14} />
                    {fill(S.targets.goalConfirmed, { goal: GOAL_LABELS[goal] })}
                  </span>
                ) : null}
              </div>
            </div>
          ) : null}
        </div>
      ) : null}
    </div>
  );
}
