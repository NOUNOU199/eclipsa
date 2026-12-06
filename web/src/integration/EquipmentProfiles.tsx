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
  const [notice, setNotice] = useState("");
  const hasPresets = Boolean(equipment.value?.[0].length);
  return (
    <section>
      <h2>Equipment profiles</h2>
      <Result error={error || equipment.error} waiting={!equipment.value} />
      {equipment.value && !equipment.value[1].length && <p>No equipment kits saved yet.</p>}
      {notice && <p role="status">{notice}</p>}
      {equipment.value?.[1].map((g) => (
        <article key={g.id}>
          <strong>{g.name}</strong> · {g.configuration.instrumentType}{" "}
          <button onClick={() => setEditing(g)}>Edit {g.name}</button>
        </article>
      ))}
      <form
        className="int-narrow int-card-form"
        key={editing?.id ?? "new"}
        onSubmit={(e) => {
          e.preventDefault();
          const d = formData(e);
          setPending(true);
          setError("");
          setNotice("");
          const options = editing
            ? {
                method: "PUT",
                body: {
                  expectedVersion: editing.version,
                  name: d.name,
                  configuration: {
                    ...editing.configuration,
                    setupMinutes: d.setup === "" ? null : Number(d.setup),
                  },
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
                setNotice("Equipment profile saved.");
                setRefresh((x) => x + 1);
              },
              (e) => setError(message(e)),
            )
            .finally(() => setPending(false));
        }}
      >
        <div className="int-field-grid int-field-grid--time">
          <label>
            Equipment profile name
            <input name="name" required maxLength={80} defaultValue={editing?.name} />
          </label>
          {editing ? (
            <label>
              Setup time (minutes)
              <input name="setup" type="number" min="0" max="1440" defaultValue={editing.configuration.setupMinutes ?? ""} />
            </label>
          ) : (
            <label>
              Equipment preset
              <select name="preset" defaultValue="" required disabled={!hasPresets}>
                <option value="" disabled>{hasPresets ? "Select equipment" : "No presets available"}</option>
                {equipment.value?.[0].map((g) => (
                  <option value={g.id} key={g.id}>
                    {g.name}
                  </option>
                ))}
              </select>
            </label>
          )}
        </div>
        <div className="int-action-row">
          <button className="int-primary" disabled={pending || (!editing && !hasPresets)}>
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
