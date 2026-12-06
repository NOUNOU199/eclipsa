import {
  useEffect,
  useMemo,
  useRef,
  useState,
  type CSSProperties,
} from "react";
import Disclosure from "../components/Disclosure";
import { api } from "../services/api";
import { useObservation } from "./ObservationContext";
import { geocodingService, type PlaceResult } from "../services/geocodingService";
import {
  FEATURE_MULTI_AREAS,
  MAX_PREFERRED_AREAS,
} from "../config/features";
import { SectionCard, InfoNote } from "./ui";
import { MapPanel, type MapMode } from "./MapPanel";
import { makeArea, DEFAULT_AREA_RADIUS_KM } from "./defaults";
import type { Area, SearchMode } from "./types";
import { S, fill } from "./strings";
import {
  ClockIcon,
  CrosshairIcon,
  MapPinIcon,
  SearchIcon,
  TrashIcon,
} from "./Icons";
import { formatMinutes } from "./time";

const RADIUS_PRESETS = [10, 20, 30, 50];
const TRAVEL_PRESETS = [30, 60, 90, 120, 180];

function PlaceSearch({
  id,
  label,
  placeholder,
  onSelect,
  autoFocus,
}: {
  id: string;
  label: string;
  placeholder: string;
  onSelect: (place: PlaceResult) => void;
  autoFocus?: boolean;
}) {
  const [query, setQuery] = useState("");
  const [results, setResults] = useState<PlaceResult[]>([]);
  const [loading, setLoading] = useState(false);
  const [open, setOpen] = useState(false);

  useEffect(() => {
    if (query.trim().length < 2) {
      setResults([]);
      return;
    }
    const controller = new AbortController();
    setLoading(true);
    const timer = window.setTimeout(() => {
      geocodingService
        .search(query, controller.signal)
        .then((places) => {
          setResults(places);
          setLoading(false);
          setOpen(true);
        })
        .catch(() => setLoading(false));
    }, 250);
    return () => {
      window.clearTimeout(timer);
      controller.abort();
    };
  }, [query]);

  return (
    <div className="obs-place-search">
      <SearchIcon className="obs-place-search__icon" size={16} />
      <input
        id={id}
        type="text"
        className="obs-input obs-place-search__input"
        placeholder={placeholder}
        aria-label={label}
        role="combobox"
        aria-expanded={open && results.length > 0}
        aria-controls={`${id}-results`}
        autoComplete="off"
        autoFocus={autoFocus}
        value={query}
        onChange={(event) => setQuery(event.target.value)}
        onFocus={() => setOpen(true)}
        onKeyDown={(event) => {
          if (event.key === "Enter" && results[0]) {
            event.preventDefault();
            onSelect(results[0]);
            setQuery("");
            setOpen(false);
          }
        }}
      />
      {loading ? <span className="obs-place-search__loading">...</span> : null}
      {open && query.trim().length >= 2 && results.length === 0 && !loading ? (
        <p className="obs-place-search__empty">No places found.</p>
      ) : null}
      {open && results.length > 0 ? (
        <ul className="obs-place-search__results" id={`${id}-results`}>
          {results.map((place) => (
            <li key={place.id}>
              <button
                type="button"
                onClick={() => {
                  onSelect(place);
                  setQuery("");
                  setOpen(false);
                }}
              >
                <MapPinIcon size={14} />
                <span>
                  {place.label}
                  <span className="obs-mono obs-place-search__coords">
                    {place.lat.toFixed(2)}, {place.lng.toFixed(2)}
                  </span>
                </span>
              </button>
            </li>
          ))}
        </ul>
      ) : null}
    </div>
  );
}

function RadiusControl({
  area,
  onChange,
  readOnly,
}: {
  area: Area;
  onChange: (radius: number) => void;
  readOnly: boolean;
}) {
  const clamp = (value: number) =>
    Math.min(200, Math.max(1, Math.round(value)));
  return (
    <div className="obs-radius">
      <div className="obs-radius__head">
        <label className="obs-label" htmlFor={`radius-number-${area.id}`}>
          {S.locations.radiusLabel}
        </label>
        <span className="obs-radius__value obs-tnum">
          {area.radiusKm} <span>{S.locations.radiusUnit}</span>
        </span>
      </div>
      <input
        id={`radius-slider-${area.id}`}
        className="obs-slider"
        type="range"
        min={1}
        max={200}
        step={1}
        value={area.radiusKm}
        disabled={readOnly}
        aria-label={S.locations.radiusRange}
        onChange={(event) => onChange(clamp(Number(event.target.value)))}
        style={
          {
            "--fill": `${((area.radiusKm - 1) / 199) * 100}%`,
          } as CSSProperties
        }
      />
      <div className="obs-radius__controls">
        <input
          id={`radius-number-${area.id}`}
          className="obs-input obs-radius__input obs-tnum"
          type="number"
          min={1}
          max={200}
          step={1}
          value={area.radiusKm}
          disabled={readOnly}
          aria-label={S.locations.radiusLabel}
          onChange={(event) => onChange(clamp(Number(event.target.value)))}
        />
        <span className="obs-radius__unit">{S.locations.radiusUnit}</span>
        <div className="obs-presets" role="group" aria-label="Radius presets">
          {RADIUS_PRESETS.map((preset) => (
            <button
              key={preset}
              type="button"
              className={`obs-chip obs-chip--sm${
                area.radiusKm === preset ? " is-selected" : ""
              }`}
              disabled={readOnly}
              onClick={() => onChange(preset)}
            >
              {preset} km
            </button>
          ))}
          <button
            type="button"
            className="obs-chip obs-chip--sm"
            disabled={readOnly}
            onClick={() => {
              document.getElementById(`radius-number-${area.id}`)?.focus();
            }}
          >
            {S.locations.custom}
          </button>
        </div>
      </div>
      <p className="obs-hint">{S.locations.radiusHelper}</p>
    </div>
  );
}

const MODE_OPTIONS: {
  value: SearchMode;
  label: string;
  hint: string;
}[] = [
  {
    value: "around_areas",
    label: S.locations.modeAround,
    hint: S.locations.modeAroundHint,
  },
  {
    value: "anywhere_within_travel_limit",
    label: S.locations.modeAnywhere,
    hint: S.locations.modeAnywhereHint,
  },
  {
    value: "fixed_site",
    label: S.locations.modeFixed,
    hint: S.locations.modeFixedHint,
  },
];

export function LocationsSection() {
  const { request, update, readOnly, notify } = useObservation();
  const [catalogueSites,setCatalogueSites]=useState<{id:string;name:string;lat:number;lon:number}[]>([]);
  const [siteMessage,setSiteMessage]=useState("");
  const center=request.fixedSite??request.start;
  useEffect(()=>{
    if(!center || request.searchMode!=="fixed_site")return;
    const controller=new AbortController();
    setCatalogueSites([]);setSiteMessage("");
    api<typeof catalogueSites>(`/sites?lat=${center.lat}&lon=${center.lng}&radiusKm=100&limit=20`,{signal:controller.signal})
      .then(rows=>{if(!controller.signal.aborted)setCatalogueSites(rows);})
      .catch(()=>{if(!controller.signal.aborted)setSiteMessage("Catalogue sites could not be loaded.");});
    return ()=>controller.abort();
  },[center?.lat,center?.lng,request.searchMode]);

  const [selectedAreaId, setSelectedAreaId] = useState<string | null>(
    request.areas[0]?.id ?? null
  );
  const [mapMode, setMapMode] = useState<MapMode>(() => {
    if (readOnly) return "pan";
    if (!request.start) return "start";
    if (request.searchMode === "fixed_site") return "fixed";
    return "area";
  });
  const [areaSearchOpen, setAreaSearchOpen] = useState(false);
  const [editingAreaId, setEditingAreaId] = useState<string | null>(null);
  const [geolocating, setGeolocating] = useState(false);
  const mapRef = useRef<HTMLDivElement>(null);
  const lastRadius = useRef(DEFAULT_AREA_RADIUS_KM);

  useEffect(() => {
    if (
      selectedAreaId &&
      request.areas.some((area) => area.id === selectedAreaId)
    ) {
      return;
    }
    setSelectedAreaId(request.areas[0]?.id ?? null);
  }, [request.areas, selectedAreaId]);

  useEffect(() => {
    if (readOnly) setMapMode("pan");
  }, [readOnly]);

  const selectStart = (place: PlaceResult) => {
    update({
      start: {
        label: place.label,
        lat: place.lat,
        lng: place.lng,
        source: "search",
        timeZone: place.timeZone,
      },
    });
    setMapMode(request.searchMode === "fixed_site" ? "fixed" : "area");
  };

  const useMyLocation = () => {
    if (!navigator.geolocation) {
      notify({ message: S.locations.geolocationUnavailable });
      return;
    }
    setGeolocating(true);
    navigator.geolocation.getCurrentPosition(
      (position) => {
        geocodingService
          .reverse(position.coords.latitude, position.coords.longitude)
          .then((place) => {
            update({
              start: {
                label: place.label,
                lat: position.coords.latitude,
                lng: position.coords.longitude,
                source: "geolocation",
                timeZone: place.timeZone,
              },
            });
            setGeolocating(false);
            setMapMode(request.searchMode === "fixed_site" ? "fixed" : "area");
          });
      },
      (error) => {
        setGeolocating(false);
        notify({
          message:
            error.code === error.PERMISSION_DENIED
              ? S.locations.geolocationDenied
              : S.locations.geolocationUnavailable,
        });
      },
      { timeout: 8000 }
    );
  };

  const pickOnMap = () => {
    setMapMode("start");
    mapRef.current?.scrollIntoView({ behavior: "smooth", block: "center" });
  };

  const addArea = (place: PlaceResult) => {
    if (request.areas.length >= MAX_PREFERRED_AREAS) {
      notify({
        message: fill(S.locations.areaLimit, { max: MAX_PREFERRED_AREAS }),
      });
      return;
    }
    const area = makeArea({
      label: place.label,
      lat: place.lat,
      lng: place.lng,
      radiusKm: lastRadius.current,
      source: "search",
    });
    update({ areas: [...request.areas, area] });
    setSelectedAreaId(area.id);
    setAreaSearchOpen(false);
  };

  const updateArea = (id: string, patch: Partial<Area>) => {
    if (patch.radiusKm) lastRadius.current = patch.radiusKm;
    update({
      areas: request.areas.map((area) =>
        area.id === id ? { ...area, ...patch } : area
      ),
    });
  };

  const removeArea = (area: Area) => {
    const index = request.areas.findIndex((item) => item.id === area.id);
    const next = request.areas.filter((item) => item.id !== area.id);
    update({ areas: next });
    notify({
      message: fill(S.targets.removed, { name: area.label }),
      actionLabel: S.targets.undo,
      onAction: () => {
        const restored = [...next];
        restored.splice(Math.max(0, index), 0, area);
        update({ areas: restored });
      },
    });
  };

  const travelDisplay = useMemo(
    () =>
      request.maxTravelMinutesOneWay === null
        ? "—"
        : formatMinutes(request.maxTravelMinutesOneWay),
    [request.maxTravelMinutesOneWay]
  );

  return (
    <SectionCard
      id="locations"
      number={S.locations.number}
      title={S.locations.title}
      helper={S.locations.helper}
    >
      <div className="obs-locations">
        <div className="obs-locations__fields">
          <div className="obs-subblock">
            <h3 className="obs-subtitle">{S.locations.startTitle}</h3>
            {request.start ? (
              <div className="obs-place-card" id="start-location" tabIndex={-1}>
                <span className="obs-place-card__icon" aria-hidden="true">
                  <MapPinIcon size={16} />
                </span>
                <span className="obs-place-card__body">
                  <span className="obs-place-card__label">
                    {request.start.label}
                  </span>
                  <span className="obs-mono obs-place-card__coords">
                    {request.start.lat.toFixed(4)},{" "}
                    {request.start.lng.toFixed(4)} · {request.start.timeZone}
                  </span>
                </span>
                <button
                  type="button"
                  className="obs-icon-btn"
                  aria-label={S.locations.edit}
                  disabled={readOnly}
                  onClick={() => {
                    const input = document.getElementById("start-search");
                    input?.focus();
                  }}
                >
                  {S.locations.edit}
                </button>
                <button
                  type="button"
                  className="obs-icon-btn obs-icon-btn--danger"
                  aria-label={S.locations.remove}
                  disabled={readOnly}
                  onClick={() => {
                    update({ start: null });
                    setMapMode("start");
                  }}
                >
                  <TrashIcon size={15} />
                </button>
              </div>
            ) : null}

            {request.start && !readOnly && (
              <Disclosure label="Check departure time zone">
                <label className="obs-field">
                  <span className="obs-label">Time zone</span>
                  <select
                    className="obs-input"
                    value={request.start.timeZone}
                    onChange={event => {
                      const timeZone = event.target.value;
                      update(current => current.start ? { start: { ...current.start, timeZone } } : {});
                    }}
                  >
                    {[...new Set([request.start.timeZone, "UTC", ...(Intl.supportedValuesOf?.("timeZone") ?? [])])].map(zone =>
                      <option key={zone} value={zone}>{zone}</option>
                    )}
                  </select>
                </label>
                <p className="obs-hint">The suggested zone is approximate. Use the time zone where you’ll depart.</p>
              </Disclosure>
            )}

            <PlaceSearch
              id="start-search"
              label={S.locations.startSearchLabel}
              placeholder={S.locations.startPlaceholder}
              onSelect={selectStart}
            />

            <div className="obs-inline-actions">
              <button
                type="button"
                className="obs-btn obs-btn--ghost obs-btn--sm"
                onClick={useMyLocation}
                disabled={readOnly || geolocating}
              >
                {geolocating ? S.locations.geolocationPending : S.locations.useMyLocation}
              </button>
              <button
                type="button"
                className="obs-btn obs-btn--ghost obs-btn--sm"
                onClick={pickOnMap}
                disabled={readOnly}
              >
                {S.locations.pickOnMap}
              </button>
            </div>
            <p className="obs-hint">{S.locations.startHelper}</p>
          </div>

          <div className="obs-subblock" id="areas-list" tabIndex={-1}>
            <div className="obs-subblock__head">
              <h3 className="obs-subtitle">
                {S.locations.areasTitle}{" "}
                <span className="obs-tnum obs-muted">
                  ({request.areas.length})
                </span>
              </h3>
            </div>

            {FEATURE_MULTI_AREAS ? (
              <>
                {request.areas.length === 0 ? (
                  <p className="obs-hint">{S.locations.noAreas}</p>
                ) : (
                  <ul className={`obs-area-list${request.searchMode === "anywhere_within_travel_limit" ? " is-dimmed" : ""}`}>
                    {request.areas.map((area, index) => (
                      <li
                        key={area.id}
                        className={`obs-area${
                          selectedAreaId === area.id ? " is-selected" : ""
                        }`}
                      >
                        <button
                          type="button"
                          className="obs-area__select"
                          aria-pressed={selectedAreaId === area.id}
                          onClick={() => {
                            setSelectedAreaId(area.id);
                            setMapMode("area");
                          }}
                        >
                          <span className="obs-area__badge obs-tnum">
                            {index + 1}
                          </span>
                          <span className="obs-area__body">
                            <span className="obs-area__label">{area.label}</span>
                            <span className="obs-hint obs-tnum">
                              {area.radiusKm} km
                            </span>
                          </span>
                        </button>
                        <div className="obs-area__actions">
                          <button
                            type="button"
                            className="obs-icon-btn"
                            aria-label={S.locations.edit}
                            disabled={readOnly}
                            onClick={() =>
                              setEditingAreaId(
                                editingAreaId === area.id ? null : area.id
                              )
                            }
                          >
                            {S.locations.edit}
                          </button>
                          <button
                            type="button"
                            className="obs-icon-btn obs-icon-btn--danger"
                            aria-label={S.locations.removeArea}
                            disabled={readOnly}
                            onClick={() => removeArea(area)}
                          >
                            <TrashIcon size={15} />
                          </button>
                        </div>
                        {editingAreaId === area.id ? (
                          <div className="obs-area__edit">
                            <PlaceSearch
                              id={`area-edit-${area.id}`}
                              label={S.locations.areaSearchLabel}
                              placeholder={S.locations.areaSearchPlaceholder}
                              autoFocus
                              onSelect={(place) => {
                                updateArea(area.id, {
                                  label: place.label,
                                  lat: place.lat,
                                  lng: place.lng,
                                });
                                setEditingAreaId(null);
                              }}
                            />
                          </div>
                        ) : null}
                        {selectedAreaId === area.id ? (
                          <RadiusControl
                            area={area}
                            readOnly={readOnly}
                            onChange={(radius) =>
                              updateArea(area.id, { radiusKm: radius })
                            }
                          />
                        ) : (
                          <button
                            type="button"
                            className="obs-text-button obs-text-button--small obs-area__radius-toggle"
                            onClick={() => setSelectedAreaId(area.id)}
                          >
                            {S.locations.legend.radius}: {area.radiusKm} km
                          </button>
                        )}
                      </li>
                    ))}
                  </ul>
                )}

                <div className="obs-inline-actions">
                  <button
                    type="button"
                    className="obs-btn obs-btn--ghost obs-btn--sm"
                    disabled={readOnly}
                    aria-expanded={areaSearchOpen}
                    onClick={() => {
                      setAreaSearchOpen((value) => !value);
                      setMapMode("area");
                    }}
                  >
                    + {S.locations.addArea}
                  </button>
                  {request.areas.length > 0 ? (
                    <span className="obs-hint">{S.locations.addAreaPrompt}</span>
                  ) : null}
                </div>
                {areaSearchOpen ? (
                  <PlaceSearch
                    id="area-search"
                    label={S.locations.areaSearchLabel}
                    placeholder={S.locations.areaSearchPlaceholder}
                    autoFocus
                    onSelect={addArea}
                  />
                ) : null}
              </>
            ) : null}
          </div>

          <fieldset className="obs-subblock obs-fieldset">
            <legend className="obs-subtitle">{S.locations.modeTitle}</legend>
            <div className="obs-option-cards">
              {MODE_OPTIONS.map((option) => (
                <label
                  key={option.value}
                  className={`obs-option-card${
                    request.searchMode === option.value ? " is-selected" : ""
                  }`}
                >
                  <input
                    type="radio"
                    name="search-mode"
                    value={option.value}
                    checked={request.searchMode === option.value}
                    disabled={readOnly}
                    onChange={() => {
                      update({ searchMode: option.value });
                      if (option.value === "fixed_site") setMapMode("fixed");
                      else if (option.value === "around_areas")
                        setMapMode("area");
                    }}
                  />
                  <span className="obs-option-card__dot" aria-hidden="true" />
                  <span>
                    <span className="obs-option-card__label">
                      {option.label}
                    </span>
                    <span className="obs-option-card__hint">{option.hint}</span>
                  </span>
                </label>
              ))}
            </div>
            {request.searchMode !== "around_areas" &&
            request.areas.length > 0 ? (
              <p className="obs-hint">{S.locations.areasDisabledNote}</p>
            ) : null}
          </fieldset>

          {request.searchMode === "fixed_site" ? (
            <div className="obs-subblock" id="fixed-site" tabIndex={-1}>
              <h3 className="obs-subtitle">{S.locations.fixedTitle}</h3>
              {catalogueSites.length>0 && <label>Nearby catalogue sites
                <select className="obs-input" disabled={readOnly} value={request.fixedSite?.siteId??""} onChange={e=>{
                  const site=catalogueSites.find(s=>s.id===e.target.value);
                  if(site)update({fixedSite:{siteId:site.id,label:site.name,lat:site.lat,lng:site.lon}});
                }}><option value="">Choose a site</option>{catalogueSites.map(s=><option key={s.id} value={s.id}>{s.name}</option>)}</select></label>}
              {siteMessage && <p role="status">{siteMessage}</p>}
              {request.fixedSite ? (
                <div className="obs-place-card">
                  <span className="obs-place-card__icon" aria-hidden="true">
                    <CrosshairIcon size={16} />
                  </span>
                  <span className="obs-place-card__body">
                    <span className="obs-place-card__label">
                      {request.fixedSite.label}
                    </span>
                    <span className="obs-mono obs-place-card__coords">
                      {request.fixedSite.lat.toFixed(4)},{" "}
                      {request.fixedSite.lng.toFixed(4)}
                    </span>
                  </span>
                  <button
                    type="button"
                    className="obs-icon-btn obs-icon-btn--danger"
                    aria-label={S.locations.remove}
                    disabled={readOnly}
                    onClick={() => update({ fixedSite: null })}
                  >
                    <TrashIcon size={15} />
                  </button>
                </div>
              ) : (
                <p className="obs-hint">{S.locations.fixedEmpty}</p>
              )}
              <button
                type="button"
                className="obs-btn obs-btn--ghost obs-btn--sm"
                onClick={() => {
                  setMapMode("fixed");
                  mapRef.current?.scrollIntoView({
                    behavior: "smooth",
                    block: "center",
                  });
                }}
                disabled={readOnly}
              >
                {S.locations.pickOnMap}
              </button>
            </div>
          ) : null}

          <div className="obs-subblock" id="max-travel" tabIndex={-1}>
            <h3 className="obs-subtitle obs-travel__title">
              {S.locations.travelTitle}
            </h3>
            <p className="obs-hint">{S.locations.travelSub}</p>
            <div className="obs-travel">
              <div className="obs-travel__display obs-tnum">
                <ClockIcon size={17} />
                <span>{travelDisplay}</span>
                <span className="obs-travel__sub">
                  {S.locations.travelUnit}
                </span>
              </div>
              <input
                id="max-travel-slider"
                type="range"
                className="obs-slider"
                min={10}
                max={480}
                step={5}
                value={request.maxTravelMinutesOneWay ?? 90}
                disabled={readOnly}
                aria-label={S.locations.travelRange}
                onChange={(event) =>
                  update({
                    maxTravelMinutesOneWay: Number(event.target.value),
                  })
                }
                style={
                  {
                    "--fill": `${
                      (((request.maxTravelMinutesOneWay ?? 90) - 10) / 470) *
                      100
                    }%`,
                  } as CSSProperties
                }
              />
              <div className="obs-travel__controls">
                <input
                  className="obs-input obs-travel__input obs-tnum"
                  type="number"
                  min={10}
                  max={480}
                  step={5}
                  value={request.maxTravelMinutesOneWay ?? ""}
                  disabled={readOnly}
                  aria-label={S.locations.travelRange}
                  placeholder="90"
                  onChange={(event) =>
                    update({
                      maxTravelMinutesOneWay:
                        event.target.value === ""
                          ? null
                          : Math.min(
                              480,
                              Math.max(10, Number(event.target.value))
                            ),
                    })
                  }
                />
                <span className="obs-radius__unit">min</span>
                <div className="obs-presets" role="group" aria-label={S.locations.travelPresets}>
                  {TRAVEL_PRESETS.map((preset) => (
                    <button
                      key={preset}
                      type="button"
                      className={`obs-chip obs-chip--sm${
                        request.maxTravelMinutesOneWay === preset
                          ? " is-selected"
                          : ""
                      }`}
                      disabled={readOnly}
                      onClick={() =>
                        update({ maxTravelMinutesOneWay: preset })
                      }
                    >
                      {preset < 60
                        ? `${preset} min`
                        : preset === 90
                        ? "1 h 30"
                        : `${preset / 60} h`}
                    </button>
                  ))}
                  <button
                    type="button"
                    className="obs-chip obs-chip--sm"
                    disabled={readOnly}
                    onClick={() =>
                      document.getElementById("max-travel-slider")?.focus()
                    }
                  >
                    {S.locations.custom}
                  </button>
                </div>
              </div>
            </div>
            <InfoNote>{S.locations.travelNote}</InfoNote>
          </div>
        </div>

        <div className="obs-locations__map" ref={mapRef}>
          <MapPanel
            selectedAreaId={selectedAreaId}
            onSelectArea={setSelectedAreaId}
            mode={mapMode}
            onModeChange={setMapMode}
          />
          <a className="obs-map-edit-link" href="#areas-list">
            {S.locations.map.editInList}
          </a>
        </div>
      </div>
    </SectionCard>
  );
}
