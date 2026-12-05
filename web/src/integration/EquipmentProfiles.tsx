import { useState } from "react";
import { api } from "../services/api";
import { formData, message, Result, useLoad, type Named } from "./ui";

type Gear = {
  instrumentType: string;
  setupMinutes?: number;
  slewSeconds?: number;
  tracking?: boolean;
  flipRequired?: boolean;
  flipMinutes?: number;
};
type Equipment = Named & { configuration: Gear; version?: number };
const loadEquipment = () =>
  Promise.all([
    api<Equipment[]>("/equipment/presets", { public: true }),
    api<Equipment[]>("/me/equipment"),
  ]);

export function EquipmentProfiles() {
  const [refresh, setRefresh] = useState(0);
  const [error, setError] = useState("");
  const [pending, setPending] = useState(false);
  const equipment = useLoad(loadEquipment, [refresh]);
  const [editing, setEditing] = useState<Equipment>();
  return (
    <section>
      <h2>Equipment profiles</h2>
      <Result error={error || equipment.error} waiting={!equipment.value} />
      {equipment.value?.[1].map((g) => (
        <article key={g.id}>
          <strong>{g.name}</strong> · {g.configuration.instrumentType}{" "}
          <button onClick={() => setEditing(g)}>Edit {g.name}</button>
        </article>
      ))}
      <form
        key={editing?.id ?? "new"}
        onSubmit={(e) => {
          e.preventDefault();
          const d = formData(e);
          setPending(true);
          setError("");
          const options = editing
            ? {
                method: "PUT",
                body: {
                  expectedVersion: editing.version,
                  name: d.name,
                  configuration: editing.configuration,
                },
              }
            : { method: "POST", body: { name: d.name, presetId: d.preset } };
          void api(
            editing ? `/me/equipment/${editing.id}` : "/me/equipment",
            options,
          )
            .then(
              () => {
                setEditing(undefined);
                setRefresh((x) => x + 1);
              },
              (e) => setError(message(e)),
            )
            .finally(() => setPending(false));
        }}
      >
        <div className="int-row">
          <label>
            Equipment profile name
            <input name="name" required defaultValue={editing?.name} />
          </label>
          {!editing && (
            <label>
              Equipment preset
              <select name="preset" required>
                {equipment.value?.[0].map((g) => (
                  <option value={g.id} key={g.id}>
                    {g.name}
                  </option>
                ))}
              </select>
            </label>
          )}
          <button disabled={pending}>
            {editing ? "Save equipment profile" : "Create equipment profile"}
          </button>
          {editing && (
            <button type="button" onClick={() => setEditing(undefined)}>
              Cancel edit
            </button>
          )}
        </div>
      </form>
    </section>
  );
}
