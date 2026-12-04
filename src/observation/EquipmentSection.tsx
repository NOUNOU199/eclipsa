import { useMemo, useState, type ReactNode } from "react";
import { useObservation } from "./ObservationContext";
import {
  SectionCard,
  InfoNote,
  Field,
  Accordion,
  UnknownButton,
} from "./ui";
import { equipmentProfileService } from "../services/equipmentProfileService";
import { defaultSetupMinutes } from "./defaults";
import type {
  EquipmentType,
  MountType,
  TrackingCapability,
} from "./types";
import { S } from "./strings";
import {
  BinocularsIcon,
  CameraIcon,
  CheckIcon,
  EyeIcon,
  MinusIcon,
  OtherIcon,
  PlusIcon,
  TelescopeIcon,
} from "./Icons";

const EQUIPMENT_TYPES: {
  value: EquipmentType;
  label: string;
  icon: ReactNode;
}[] = [
  { value: "naked_eye", label: S.equipment.types.naked_eye, icon: <EyeIcon size={20} /> },
  { value: "binoculars", label: S.equipment.types.binoculars, icon: <BinocularsIcon size={20} /> },
  { value: "telescope", label: S.equipment.types.telescope, icon: <TelescopeIcon size={20} /> },
  { value: "camera", label: S.equipment.types.camera, icon: <CameraIcon size={20} /> },
  { value: "telescope_camera", label: S.equipment.types.telescope_camera, icon: <CameraIcon size={20} /> },
  { value: "other", label: S.equipment.types.other, icon: <OtherIcon size={20} /> },
];

const ACCESSORY_OPTIONS = {
  filters: S.equipment.accessoryOptions.filters,
  tracker: S.equipment.accessoryOptions.tracker,
  dew_heater: S.equipment.accessoryOptions.dew_heater,
  red_torch: S.equipment.accessoryOptions.red_torch,
  counterweight: S.equipment.accessoryOptions.counterweight,
  power: S.equipment.accessoryOptions.power,
};

export function EquipmentSection() {
  const { request, update, readOnly, notify } = useObservation();
  const equipment = request.equipment;
  const [customAccessory, setCustomAccessory] = useState("");
  const [saveOpen, setSaveOpen] = useState(false);
  const [profileName, setProfileName] = useState("");
  const profiles = useMemo(
    () => equipmentProfileService.list(),
    // eslint-disable-next-line react-hooks/exhaustive-deps
    [request.updatedAt, saveOpen]
  );

  const patch = (value: Partial<typeof equipment>) => {
    update({ equipment: { ...equipment, ...value } });
  };

  const patchTelescope = (value: Partial<typeof equipment.telescope>) => {
    patch({ telescope: { ...equipment.telescope, ...value } });
  };
  const patchBinoculars = (value: Partial<typeof equipment.binoculars>) => {
    patch({ binoculars: { ...equipment.binoculars, ...value } });
  };
  const patchCamera = (value: Partial<typeof equipment.camera>) => {
    patch({ camera: { ...equipment.camera, ...value } });
  };
  const patchOther = (value: Partial<typeof equipment.other>) => {
    patch({ other: { ...equipment.other, ...value } });
  };

  const isUnknown = (path: string) => request.unknowns.includes(path);
  const toggleUnknown = (path: string) => {
    const exists = request.unknowns.includes(path);
    update({
      unknowns: exists
        ? request.unknowns.filter((item) => item !== path)
        : [...request.unknowns, path],
    });
  };

  const changeType = (value: EquipmentType) => {
    patch({
      type: value,
      setupTimeMin: equipment.setupTimeIsDefault
        ? defaultSetupMinutes(value)
        : equipment.setupTimeMin,
    });
  };

  const loadProfile = (id: string) => {
    const profile = profiles.find((item) => item.id === id);
    if (!profile) {
      patch({ profileId: null });
      return;
    }
    update({
      equipment: {
        ...(JSON.parse(JSON.stringify(profile.equipment)) as typeof equipment),
        profileId: profile.id,
      },
    });
  };

  const saveProfile = () => {
    if (!profileName.trim()) return;
    equipmentProfileService.save(profileName.trim(), equipment);
    notify({ message: S.equipment.profileSaved });
    setSaveOpen(false);
    setProfileName("");
  };

  const toggleAccessory = (value: string) => {
    const exists = equipment.accessories.includes(value);
    patch({
      accessories: exists
        ? equipment.accessories.filter((item) => item !== value)
        : [...equipment.accessories, value],
    });
  };

  const parseBinoculars = () => {
    const match = /^\s*(\d+)\s*[xX×]\s*(\d+)\s*$/.exec(
      equipment.binoculars.typed
    );
    if (!match) return;
    patchBinoculars({
      magnification: match[1],
      objectiveMm: match[2],
    });
  };

  const showTelescope =
    equipment.type === "telescope" || equipment.type === "telescope_camera";
  const showCamera =
    equipment.type === "camera" || equipment.type === "telescope_camera";
  const showBinoculars = equipment.type === "binoculars";
  const showOther = equipment.type === "other";

  return (
    <SectionCard
      id="equipment"
      number={S.equipment.number}
      title={S.equipment.title}
      helper={S.equipment.helper}
    >
      <div className="obs-profile-bar">
        <div className="obs-field obs-profile-bar__select">
          <label className="obs-label" htmlFor="equipment-profile">
            {S.equipment.profileLabel}
          </label>
          <select
            id="equipment-profile"
            className="obs-input"
            value={equipment.profileId ?? ""}
            disabled={readOnly}
            onChange={(event) => loadProfile(event.target.value)}
          >
            <option value="">{S.equipment.noProfiles}</option>
            {profiles.map((profile) => (
              <option key={profile.id} value={profile.id}>
                {profile.name}
              </option>
            ))}
          </select>
        </div>
        <div className="obs-profile-bar__actions">
          <button
            type="button"
            className="obs-btn obs-btn--ghost obs-btn--sm"
            onClick={() => {
              patch({ profileId: null });
              document.getElementById("equipment-type")?.focus();
            }}
            disabled={readOnly}
          >
            {S.equipment.editForPlan}
          </button>
          <button
            type="button"
            className="obs-btn obs-btn--ghost obs-btn--sm"
            onClick={() => setSaveOpen((value) => !value)}
            disabled={readOnly}
          >
            {S.equipment.saveAsProfile}
          </button>
        </div>
      </div>

      {saveOpen ? (
        <div className="obs-profile-save">
          <input
            className="obs-input"
            type="text"
            placeholder={S.equipment.profileNamePrompt}
            aria-label={S.equipment.profileNamePrompt}
            value={profileName}
            onChange={(event) => setProfileName(event.target.value)}
          />
          <button
            type="button"
            className="obs-btn obs-btn--light obs-btn--sm"
            onClick={saveProfile}
          >
            {S.misc.add}
          </button>
        </div>
      ) : null}

      <fieldset className="obs-fieldset" id="equipment-type" tabIndex={-1}>
        <legend className="obs-label">{S.equipment.typeLabel}</legend>
        <div className="obs-equipment-types">
          {EQUIPMENT_TYPES.map((option) => (
            <label
              key={option.value}
              className={`obs-equipment-type${
                equipment.type === option.value ? " is-selected" : ""
              }`}
            >
              <input
                type="radio"
                name="equipment-type"
                value={option.value ?? ""}
                checked={equipment.type === option.value}
                disabled={readOnly}
                onChange={() => changeType(option.value)}
              />
              <span aria-hidden="true">{option.icon}</span>
              <span>{option.label}</span>
            </label>
          ))}
        </div>
      </fieldset>

      {showTelescope ? (
        <div className="obs-subblock">
          <h3 className="obs-subtitle">{S.equipment.telescope.legend}</h3>
          <div className="obs-two-col">
            <Field
              label={S.equipment.telescope.model}
              htmlFor="telescope-model"
            >
              <input
                id="telescope-model"
                className="obs-input"
                type="text"
                value={equipment.telescope.model}
                disabled={readOnly}
                onChange={(event) =>
                  patchTelescope({ model: event.target.value })
                }
              />
            </Field>
            <Field label={S.equipment.telescope.mount} htmlFor="telescope-mount">
              <div className="obs-unknown-field">
                <select
                  id="telescope-mount"
                  className="obs-input"
                  value={equipment.telescope.mount ?? ""}
                  disabled={readOnly || isUnknown("equipment.telescope.mount")}
                  onChange={(event) =>
                    patchTelescope({
                      mount: (event.target.value as MountType) || null,
                    })
                  }
                >
                  <option value="">—</option>
                  <option value="alt_az">{S.equipment.mount.alt_az}</option>
                  <option value="equatorial">
                    {S.equipment.mount.equatorial}
                  </option>
                  <option value="dobsonian">
                    {S.equipment.mount.dobsonian}
                  </option>
                  <option value="other">{S.equipment.mount.other}</option>
                  <option value="unknown">{S.equipment.mount.unknown}</option>
                </select>
                <UnknownButton
                  active={isUnknown("equipment.telescope.mount")}
                  onClick={() => toggleUnknown("equipment.telescope.mount")}
                />
              </div>
            </Field>
          </div>
          <div className="obs-two-col">
            <Field
              label={S.equipment.telescope.tracking}
              htmlFor="telescope-tracking"
            >
              <div className="obs-unknown-field">
                <select
                  id="telescope-tracking"
                  className="obs-input"
                  value={equipment.telescope.tracking ?? ""}
                  disabled={
                    readOnly || isUnknown("equipment.telescope.tracking")
                  }
                  onChange={(event) =>
                    patchTelescope({
                      tracking:
                        (event.target.value as TrackingCapability) || null,
                    })
                  }
                >
                  <option value="">—</option>
                  <option value="none">{S.equipment.tracking.none}</option>
                  <option value="single_axis">
                    {S.equipment.tracking.single_axis}
                  </option>
                  <option value="two_axis_goto">
                    {S.equipment.tracking.two_axis_goto}
                  </option>
                  <option value="unknown">{S.equipment.tracking.unknown}</option>
                </select>
                <UnknownButton
                  active={isUnknown("equipment.telescope.tracking")}
                  onClick={() => toggleUnknown("equipment.telescope.tracking")}
                />
              </div>
            </Field>
            <Field
              label={`${S.equipment.telescope.aperture}`}
              htmlFor="telescope-aperture"
            >
              <div className="obs-unknown-field">
                <input
                  id="telescope-aperture"
                  className="obs-input obs-tnum"
                  type="number"
                  min={0}
                  value={equipment.telescope.apertureMm}
                  disabled={readOnly || isUnknown("equipment.telescope.aperture")}
                  onChange={(event) =>
                    patchTelescope({ apertureMm: event.target.value })
                  }
                />
                <UnknownButton
                  active={isUnknown("equipment.telescope.aperture")}
                  onClick={() => toggleUnknown("equipment.telescope.aperture")}
                />
              </div>
            </Field>
          </div>

          <Accordion title={S.equipment.advanced}>
            <div className="obs-two-col">
              <Field
                label={`${S.equipment.telescope.focalLength} ${S.equipment.telescope.focalLengthHint}`}
                htmlFor="telescope-focal"
              >
                <div className="obs-unknown-field">
                  <input
                    id="telescope-focal"
                    className="obs-input obs-tnum"
                    type="number"
                    min={0}
                    value={equipment.telescope.focalLengthMm}
                    disabled={
                      readOnly || isUnknown("equipment.telescope.focalLength")
                    }
                    onChange={(event) =>
                      patchTelescope({ focalLengthMm: event.target.value })
                    }
                  />
                  <UnknownButton
                    active={isUnknown("equipment.telescope.focalLength")}
                    onClick={() =>
                      toggleUnknown("equipment.telescope.focalLength")
                    }
                  />
                </div>
              </Field>
              <Field
                label={S.equipment.telescope.slew}
                htmlFor="telescope-slew"
              >
                <div className="obs-unknown-field">
                  <input
                    id="telescope-slew"
                    className="obs-input"
                    type="text"
                    placeholder={S.equipment.telescope.slewPlaceholder}
                    value={equipment.telescope.slewLimits}
                    disabled={
                      readOnly || isUnknown("equipment.telescope.slew")
                    }
                    onChange={(event) =>
                      patchTelescope({ slewLimits: event.target.value })
                    }
                  />
                  <UnknownButton
                    active={isUnknown("equipment.telescope.slew")}
                    onClick={() => toggleUnknown("equipment.telescope.slew")}
                  />
                </div>
              </Field>
            </div>

            {equipment.telescope.mount === "equatorial" ? (
              <div className="obs-two-col" id="telescope-meridian">
                <Field label={S.equipment.telescope.meridian}>
                  <div className="obs-unknown-field">
                    <select
                      className="obs-input"
                      value={
                        equipment.telescope.meridianFlipNeeded ?? ""
                      }
                      disabled={
                        readOnly || isUnknown("equipment.telescope.meridian")
                      }
                      onChange={(event) =>
                        patchTelescope({
                          meridianFlipNeeded:
                            (event.target
                              .value as typeof equipment.telescope.meridianFlipNeeded) ||
                            null,
                        })
                      }
                    >
                      <option value="">—</option>
                      <option value="yes">{S.misc.yes}</option>
                      <option value="no">{S.misc.no}</option>
                      <option value="unknown">
                        {S.equipment.mount.unknown}
                      </option>
                    </select>
                    <UnknownButton
                      active={isUnknown("equipment.telescope.meridian")}
                      onClick={() =>
                        toggleUnknown("equipment.telescope.meridian")
                      }
                    />
                  </div>
                </Field>
                <Field
                  label={S.equipment.telescope.meridianBuffer}
                  htmlFor="meridian-buffer"
                >
                  <input
                    id="meridian-buffer"
                    className="obs-input obs-tnum"
                    type="number"
                    min={0}
                    value={equipment.telescope.meridianFlipBufferMin}
                    disabled={readOnly}
                    onChange={(event) =>
                      patchTelescope({
                        meridianFlipBufferMin: event.target.value,
                      })
                    }
                  />
                </Field>
              </div>
            ) : null}
          </Accordion>
        </div>
      ) : null}

      {showBinoculars ? (
        <div className="obs-subblock">
          <h3 className="obs-subtitle">{S.equipment.binoculars.legend}</h3>
          <Field
            label={S.equipment.binoculars.typed}
            htmlFor="binocular-typed"
            hint="Enter values like 10x50 to fill both fields."
          >
            <div className="obs-inline-actions">
              <input
                id="binocular-typed"
                className="obs-input"
                type="text"
                placeholder={S.equipment.binoculars.typedPlaceholder}
                value={equipment.binoculars.typed}
                disabled={readOnly}
                onChange={(event) =>
                  patchBinoculars({ typed: event.target.value })
                }
              />
              <button
                type="button"
                className="obs-btn obs-btn--ghost obs-btn--sm"
                onClick={parseBinoculars}
                disabled={readOnly}
              >
                {S.equipment.binoculars.parse}
              </button>
            </div>
          </Field>
          <div className="obs-two-col">
            <Field
              label={S.equipment.binoculars.magnification}
              htmlFor="binocular-magnification"
            >
              <div className="obs-unknown-field">
                <input
                  id="binocular-magnification"
                  className="obs-input obs-tnum"
                  type="number"
                  min={0}
                  value={equipment.binoculars.magnification}
                  disabled={
                    readOnly || isUnknown("equipment.binoculars.magnification")
                  }
                  onChange={(event) =>
                    patchBinoculars({ magnification: event.target.value })
                  }
                />
                <UnknownButton
                  active={isUnknown("equipment.binoculars.magnification")}
                  onClick={() =>
                    toggleUnknown("equipment.binoculars.magnification")
                  }
                />
              </div>
            </Field>
            <Field
              label={S.equipment.binoculars.objective}
              htmlFor="binocular-objective"
            >
              <div className="obs-unknown-field">
                <input
                  id="binocular-objective"
                  className="obs-input obs-tnum"
                  type="number"
                  min={0}
                  value={equipment.binoculars.objectiveMm}
                  disabled={
                    readOnly || isUnknown("equipment.binoculars.objective")
                  }
                  onChange={(event) =>
                    patchBinoculars({ objectiveMm: event.target.value })
                  }
                />
                <UnknownButton
                  active={isUnknown("equipment.binoculars.objective")}
                  onClick={() =>
                    toggleUnknown("equipment.binoculars.objective")
                  }
                />
              </div>
            </Field>
          </div>
        </div>
      ) : null}

      {showCamera ? (
        <div className="obs-subblock">
          <h3 className="obs-subtitle">{S.equipment.camera.legend}</h3>
          <div className="obs-two-col">
            <Field label={S.equipment.camera.model} htmlFor="camera-model">
              <div className="obs-unknown-field">
                <input
                  id="camera-model"
                  className="obs-input"
                  type="text"
                  value={equipment.camera.cameraModel}
                  disabled={readOnly || isUnknown("equipment.camera.model")}
                  onChange={(event) =>
                    patchCamera({ cameraModel: event.target.value })
                  }
                />
                <UnknownButton
                  active={isUnknown("equipment.camera.model")}
                  onClick={() => toggleUnknown("equipment.camera.model")}
                />
              </div>
            </Field>
            <Field label={S.equipment.camera.lens} htmlFor="camera-lens">
              <input
                id="camera-lens"
                className="obs-input"
                type="text"
                value={equipment.camera.lens}
                disabled={readOnly}
                onChange={(event) =>
                  patchCamera({ lens: event.target.value })
                }
              />
            </Field>
          </div>
          <div className="obs-two-col">
            <Field label={S.equipment.camera.mount} htmlFor="camera-mount">
              <select
                id="camera-mount"
                className="obs-input"
                value={equipment.camera.mount ?? ""}
                disabled={readOnly || isUnknown("equipment.camera.mount")}
                onChange={(event) =>
                  patchCamera({
                    mount: (event.target.value as MountType) || null,
                  })
                }
              >
                <option value="">—</option>
                <option value="alt_az">{S.equipment.mount.alt_az}</option>
                <option value="equatorial">{S.equipment.mount.equatorial}</option>
                <option value="other">{S.equipment.mount.other}</option>
                <option value="unknown">{S.equipment.mount.unknown}</option>
              </select>
            </Field>
            <Field
              label={S.equipment.camera.tracking}
              htmlFor="camera-tracking"
            >
              <div className="obs-unknown-field">
                <select
                  id="camera-tracking"
                  className="obs-input"
                  value={equipment.camera.tracking ?? ""}
                  disabled={
                    readOnly || isUnknown("equipment.camera.tracking")
                  }
                  onChange={(event) =>
                    patchCamera({
                      tracking:
                        (event.target.value as TrackingCapability) || null,
                    })
                  }
                >
                  <option value="">—</option>
                  <option value="none">{S.equipment.tracking.none}</option>
                  <option value="single_axis">
                    {S.equipment.tracking.single_axis}
                  </option>
                  <option value="two_axis_goto">
                    {S.equipment.tracking.two_axis_goto}
                  </option>
                  <option value="unknown">
                    {S.equipment.tracking.unknown}
                  </option>
                </select>
                <UnknownButton
                  active={isUnknown("equipment.camera.tracking")}
                  onClick={() => toggleUnknown("equipment.camera.tracking")}
                />
              </div>
            </Field>
          </div>
          <Field
            label={S.equipment.camera.accessories}
            htmlFor="camera-accessories"
          >
            <input
              id="camera-accessories"
              className="obs-input"
              type="text"
              value={equipment.camera.accessories}
              disabled={readOnly}
              onChange={(event) =>
                patchCamera({ accessories: event.target.value })
              }
            />
          </Field>
        </div>
      ) : null}

      {showOther ? (
        <div className="obs-subblock">
          <div className="obs-two-col">
            <Field label={S.equipment.other.name} htmlFor="other-name">
              <input
                id="other-name"
                className="obs-input"
                type="text"
                value={equipment.other.name}
                disabled={readOnly}
                onChange={(event) =>
                  patchOther({ name: event.target.value })
                }
              />
            </Field>
            <Field
              label={S.equipment.other.description}
              htmlFor="other-description"
            >
              <input
                id="other-description"
                className="obs-input"
                type="text"
                value={equipment.other.description}
                disabled={readOnly}
                onChange={(event) =>
                  patchOther({ description: event.target.value })
                }
              />
            </Field>
          </div>
        </div>
      ) : null}

      <div className="obs-two-col">
        <Field label={S.equipment.setup} htmlFor="setup-time">
          <div className="obs-stepper">
            <button
              type="button"
              className="obs-stepper__btn"
              aria-label="Decrease setup time"
              disabled={readOnly}
              onClick={() =>
                patch({
                  setupTimeMin: Math.max(0, equipment.setupTimeMin - 5),
                  setupTimeIsDefault: false,
                })
              }
            >
              <MinusIcon size={15} />
            </button>
            <input
              id="setup-time"
              className="obs-input obs-stepper__input obs-tnum"
              type="number"
              min={0}
              step={5}
              value={equipment.setupTimeMin}
              disabled={readOnly}
              onChange={(event) =>
                patch({
                  setupTimeMin: Math.max(0, Number(event.target.value) || 0),
                  setupTimeIsDefault: false,
                })
              }
            />
            <button
              type="button"
              className="obs-stepper__btn"
              aria-label="Increase setup time"
              disabled={readOnly}
              onClick={() =>
                patch({
                  setupTimeMin: equipment.setupTimeMin + 5,
                  setupTimeIsDefault: false,
                })
              }
            >
              <PlusIcon size={15} />
            </button>
            {equipment.setupTimeIsDefault ? (
              <span className="obs-tag">{S.equipment.setupSuggested}</span>
            ) : null}
          </div>
        </Field>
        <Field
          label={S.equipment.limitations}
          htmlFor="equipment-limitations"
        >
          <input
            id="equipment-limitations"
            className="obs-input"
            type="text"
            value={equipment.limitations}
            disabled={readOnly}
            onChange={(event) =>
              patch({ limitations: event.target.value })
            }
          />
        </Field>
      </div>

      <div className="obs-subblock">
        <h3 className="obs-subtitle">
          {S.equipment.accessories}
          {equipment.accessories.length > 0 ? (
            <span className="obs-count-badge obs-tnum">
              {equipment.accessories.length}
            </span>
          ) : null}
        </h3>
        <p className="obs-hint">{S.equipment.accessoriesHint}</p>
        <div className="obs-chipgroup">
          {Object.entries(ACCESSORY_OPTIONS).map(([value, label]) => {
            const active = equipment.accessories.includes(value);
            return (
              <button
                key={value}
                type="button"
                className={`obs-chip${active ? " is-selected" : ""}`}
                aria-pressed={active}
                disabled={readOnly}
                onClick={() => toggleAccessory(value)}
              >
                {active ? <CheckIcon size={13} /> : null}
                {label}
              </button>
            );
          })}
          {equipment.accessories
            .filter((item) => !(item in ACCESSORY_OPTIONS))
            .map((item) => (
              <button
                key={item}
                type="button"
                className="obs-chip is-selected"
                aria-pressed
                disabled={readOnly}
                onClick={() => toggleAccessory(item)}
              >
                <CheckIcon size={13} />
                {item}
              </button>
            ))}
        </div>
        <div className="obs-inline-actions">
          <input
            className="obs-input obs-inline-input"
            type="text"
            placeholder={S.equipment.customAccessoryPlaceholder}
            aria-label={S.equipment.customAccessory}
            value={customAccessory}
            disabled={readOnly}
            onChange={(event) => setCustomAccessory(event.target.value)}
            onKeyDown={(event) => {
              if (event.key === "Enter" && customAccessory.trim()) {
                toggleAccessory(customAccessory.trim());
                setCustomAccessory("");
              }
            }}
          />
          <button
            type="button"
            className="obs-btn obs-btn--ghost obs-btn--sm"
            disabled={readOnly || !customAccessory.trim()}
            onClick={() => {
              toggleAccessory(customAccessory.trim());
              setCustomAccessory("");
            }}
          >
            {S.equipment.add}
          </button>
        </div>
      </div>

      <InfoNote>
        Unknown technical details stay marked as unknown and may reduce how
        confidently we can compare sites.
      </InfoNote>
    </SectionCard>
  );
}
