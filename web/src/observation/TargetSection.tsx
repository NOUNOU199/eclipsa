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

export function TargetSection() {
  const { request, update, readOnly } = useObservation();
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
      catalogueId: object.catalogueId, apiTargetId:object.id,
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
          catalogueId: object.catalogueId, apiTargetId:object.id,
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
    update({ targets: request.targets.filter((item) => item.id !== target.id) });
    setLiveMessage(fill(S.targets.removed, { name: target.name }));
    document.getElementById("target-search")?.focus();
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
        readOnly={readOnly}
        pickedRows={request.targets.length > 0 ? (
          <ul className="obs-target-list" aria-label={S.targets.selectedTitle}>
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
        ) : null}
      />

      <BeginnerPanel
        goal={request.beginnerGoal}
        confirmed={request.beginnerGoalConfirmed}
        isAdded={isAdded}
        onConfirm={confirmBeginner}
      />

      <div className="visually-hidden" aria-live="polite">
        {liveMessage}
      </div>
    </SectionCard>
  );
}
