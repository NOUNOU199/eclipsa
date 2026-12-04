import { useRef, useState, type DragEvent } from "react";
import { useObservation } from "./ObservationContext";
import { TargetCombobox } from "./TargetCombobox";
import { BeginnerPanel } from "./BeginnerPanel";
import { TargetCard } from "./TargetCard";
import { SectionCard } from "./ui";
import { makeTarget } from "./defaults";
import type {
  BeginnerGoal,
  CatalogueObject,
  CategoryFilter,
  Target,
} from "./types";
import { S, fill } from "./strings";
import { ClusterIcon, StarIcon } from "./Icons";

export function TargetSection() {
  const { request, update, readOnly, notify } = useObservation();
  const [category, setCategory] = useState<CategoryFilter>("all");
  const [liveMessage, setLiveMessage] = useState("");
  const dragIndex = useRef<number | null>(null);

  const isAdded = (object: CatalogueObject) =>
    request.targets.some(
      (target) =>
        (object.catalogueId && target.catalogueId === object.catalogueId) ||
        target.name === object.name
    );

  const addObject = (object: CatalogueObject) => {
    if (readOnly || isAdded(object)) return;
    const target = makeTarget({
      name: object.name,
      category: object.category,
      catalogueId: object.catalogueId,
    });
    update({ targets: [...request.targets, target] });
    setLiveMessage(fill(S.targets.addedAnnounce, { name: object.name }));
  };

  const confirmBeginner = (
    goal: BeginnerGoal,
    objects: CatalogueObject[]
  ) => {
    if (readOnly) return;
    const additions = objects
      .filter((object) => !isAdded(object))
      .map((object) =>
        makeTarget({
          name: object.name,
          category: object.category,
          catalogueId: object.catalogueId,
        })
      );
    update({
      beginnerGoal: goal,
      beginnerGoalConfirmed: true,
      targets: [...request.targets, ...additions],
    });
    if (additions.length > 0) {
      setLiveMessage(`${additions.length} suggested targets added`);
    }
  };

  const changeTarget = (id: string, next: Target) => {
    update({
      targets: request.targets.map((target) =>
        target.id === id ? next : target
      ),
    });
  };

  const removeTarget = (target: Target) => {
    const index = request.targets.findIndex((item) => item.id === target.id);
    const nextTargets = request.targets.filter((item) => item.id !== target.id);
    update({ targets: nextTargets });
    notify({
      message: fill(S.targets.removed, { name: target.name }),
      actionLabel: S.targets.undo,
      onAction: () => {
        const restored = [...nextTargets];
        restored.splice(Math.max(0, index), 0, target);
        update({ targets: restored });
      },
    });
  };

  const moveTarget = (index: number, direction: -1 | 1) => {
    const next = [...request.targets];
    const destination = index + direction;
    if (destination < 0 || destination >= next.length) return;
    const [item] = next.splice(index, 1);
    next.splice(destination, 0, item);
    update({ targets: next });
    setLiveMessage(
      `${item.name} moved to position ${destination + 1} of ${next.length}`
    );
  };

  const onDrop = (index: number) => (event: DragEvent<HTMLElement>) => {
    event.preventDefault();
    const from = dragIndex.current;
    dragIndex.current = null;
    if (from === null || from === index) return;
    const next = [...request.targets];
    const [item] = next.splice(from, 1);
    next.splice(index, 0, item);
    update({ targets: next });
  };

  return (
    <SectionCard
      id="targets"
      number={S.targets.number}
      title={S.targets.title}
      helper={S.targets.helper}
    >
      <TargetCombobox
        category={category}
        onCategoryChange={setCategory}
        onAdd={addObject}
        isAdded={isAdded}
      />

      <BeginnerPanel
        goal={request.beginnerGoal}
        confirmed={request.beginnerGoalConfirmed}
        isAdded={isAdded}
        onConfirm={confirmBeginner}
      />

      <div className="obs-targets-list">
        <div className="obs-targets-list__head">
          <h3 className="obs-subtitle">
            {S.targets.selectedTitle}{" "}
            <span className="obs-tnum obs-muted">
              ({request.targets.length})
            </span>
          </h3>
        </div>

        {request.targets.length === 0 ? (
          <div className="obs-empty">
            {request.beginnerGoalConfirmed ? (
              <ClusterIcon size={20} />
            ) : (
              <StarIcon size={20} />
            )}
            <p>{S.targets.selectedEmpty}</p>
          </div>
        ) : (
          <>
            <ul
              className="obs-chipstrip"
              aria-label={S.targets.chipStripLabel}
            >
              {request.targets.map((target) => (
                <li key={target.id} className="obs-chip obs-chip--static">
                  {target.name}
                  {target.catalogueId ? (
                    <span className="obs-mono">{target.catalogueId}</span>
                  ) : null}
                </li>
              ))}
            </ul>
            <ul className="obs-target-list">
              {request.targets.map((target, index) => (
                <TargetCard
                  key={target.id}
                  target={target}
                  index={index}
                  total={request.targets.length}
                  readOnly={readOnly}
                  onChange={(next) => changeTarget(target.id, next)}
                  onRemove={() => removeTarget(target)}
                  onMove={(direction) => moveTarget(index, direction)}
                  onDragStart={() => {
                    dragIndex.current = index;
                  }}
                  onDragOver={(event) => event.preventDefault()}
                  onDrop={onDrop(index)}
                />
              ))}
            </ul>
            <p className="obs-hint obs-targets-list__note">
              {S.targets.reorderNote}
            </p>
          </>
        )}
      </div>

      <div className="visually-hidden" aria-live="polite">
        {liveMessage}
      </div>
    </SectionCard>
  );
}
