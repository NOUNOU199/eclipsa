import {
  useCallback,
  useEffect,
  useRef,
  useState,
  type KeyboardEvent as ReactKeyboardEvent,
} from "react";
import { Expand } from "lucide-react";
import type {
  Map as MLMap,
  Marker as MLMarker,
  MapMouseEvent,
} from "maplibre-gl";
import "maplibre-gl/dist/maplibre-gl.css";
import maplibreWorkerUrl from "maplibre-gl/dist/maplibre-gl-worker.mjs?url";
import { useNightVision } from "./NightVision";
import { useObservation } from "./ObservationContext";
import { geocodingService } from "../services/geocodingService";
import {
  MAP_CAMERA_IDLE_MS,
  MAP_STYLE_URL,
  MAX_PREFERRED_AREAS,
  APPROX_AVERAGE_SPEED_KMH,
} from "../config/features";
import { S, fill } from "./strings";
import { makeArea } from "./defaults";
import {
  circleCollection,
  circleFeature,
  destinationPoint,
  distanceKm,
  formatCoords,
  type LngLatPoint,
} from "./geo";
import type { StartLocation } from "./types";
import {
  CrosshairIcon,
  LocateIcon,
  MinusIcon,
  PlusIcon,
  SearchIcon,
} from "./Icons";

export type MapMode = "start" | "area" | "fixed" | "pan";
type GeoModule = typeof import("maplibre-gl");

const EMPTY = circleCollection([]);

function reverseLabel(
  lat: number,
  lng: number,
  kind: "start" | "area" | "fixed",
  areaId?: string
) {
  return geocodingService
    .reverse(lat, lng)
    .catch(() => ({
      id: `${lat}-${lng}`,
      label: formatCoords(lng, lat),
      lat,
      lng,
      timeZone: "UTC",
      source: "local" as const,
    }))
    .then((place) => ({ ...place, kind, areaId }));
}

export function MapPanel({
  selectedAreaId,
  onSelectArea,
  mode,
  onModeChange,
}: {
  selectedAreaId: string | null;
  onSelectArea: (id: string | null) => void;
  mode: MapMode;
  onModeChange: (mode: MapMode) => void;
}) {
  const { request, update, readOnly, notify } = useObservation();
  const { enabled: nightVision } = useNightVision();
  const [status, setStatus] = useState<"loading" | "ready" | "error">(
    "loading"
  );
  const [retryKey, setRetryKey] = useState(0);
  const setMode = onModeChange;
  const [cursor, setCursor] = useState<{ lng: number; lat: number } | null>(
    null
  );
  const [legendOpen, setLegendOpen] = useState(false);
  const [expanded, setExpanded] = useState(false);
  const [searchQuery, setSearchQuery] = useState("");
  const [searchResults, setSearchResults] = useState<
    Awaited<ReturnType<typeof geocodingService.search>>
  >([]);
  const [searching, setSearching] = useState(false);
  const [placing, setPlacing] = useState(false);

  const mapRef = useRef<MLMap | null>(null);
  const moduleRef = useRef<GeoModule | null>(null);
  const startMarker = useRef<MLMarker | null>(null);
  const fixedMarker = useRef<MLMarker | null>(null);
  const areaMarkers = useRef(new Map<string, MLMarker>());
  const handleMarker = useRef<MLMarker | null>(null);
  const travelLabel = useRef<MLMarker | null>(null);
  const lastInteraction = useRef(0);
  const cameraTimer = useRef(0);
  const requestRef = useRef(request);
  const lastRadius = useRef(30);
  const autoFitInit = useRef(false);
  const shellRef = useRef<HTMLDivElement>(null);
  const doneRef = useRef<HTMLButtonElement>(null);
  const previousFocus = useRef<HTMLElement | null>(null);
  const selectedAreaIdRef = useRef(selectedAreaId);
  const modeRef = useRef(mode);

  useEffect(() => {
    requestRef.current = request;
    selectedAreaIdRef.current = selectedAreaId;
    modeRef.current = mode;
  }, [request, selectedAreaId, mode]);

  const fitAll = useCallback((animate = true) => {
    const map = mapRef.current;
    if (!map) return;
    const points: LngLatPoint[] = [];
    if (requestRef.current.start) points.push(requestRef.current.start);
    if (requestRef.current.fixedSite) points.push(requestRef.current.fixedSite);
    for (const area of requestRef.current.areas) {
      points.push(area);
      points.push(destinationPoint(area, area.radiusKm, 90));
      points.push(destinationPoint(area, area.radiusKm, 270));
      points.push(destinationPoint(area, area.radiusKm, 0));
      points.push(destinationPoint(area, area.radiusKm, 180));
    }
    if (points.length === 0) return;
    const lngs = points.map((point) => point.lng);
    const lats = points.map((point) => point.lat);
    const bounds: [[number, number], [number, number]] = [
      [Math.min(...lngs), Math.min(...lats)],
      [Math.max(...lngs), Math.max(...lats)],
    ];
    const reduced = window.matchMedia("(prefers-reduced-motion: reduce)")
      .matches;
    const options = {
      padding: 48,
      maxZoom: 13,
      duration: animate && !reduced ? 700 : 0,
    };
    map.fitBounds(bounds, options);
  }, []);

  const resetView = useCallback(() => {
    const map = mapRef.current;
    if (!map) return;
    const camera = requestRef.current.mapCamera;
    const start = requestRef.current.start;
    const reduced = window.matchMedia("(prefers-reduced-motion: reduce)")
      .matches;
    if (camera) {
      map.flyTo({
        center: [camera.lng, camera.lat],
        zoom: camera.zoom,
        duration: reduced ? 0 : 600,
      });
    } else if (start) {
      map.flyTo({
        center: [start.lng, start.lat],
        zoom: 8,
        duration: reduced ? 0 : 600,
      });
    } else {
      fitAll(true);
    }
  }, [fitAll]);

  const flyTo = useCallback((lng: number, lat: number, zoom = 10) => {
    const map = mapRef.current;
    if (!map) return;
    const reduced = window.matchMedia("(prefers-reduced-motion: reduce)")
      .matches;
    map.flyTo({
      center: [lng, lat],
      zoom,
      duration: reduced ? 0 : 800,
      essential: true,
    });
  }, []);

  // Create the map once (retry recreates it).
  useEffect(() => {
    let cancelled = false;
    setStatus("loading");

    import("maplibre-gl")
      .then((maplibre) => {
        if (cancelled) return;
        const node = document.getElementById("obs-map-canvas");
        if (!node) return;
        moduleRef.current = maplibre;
        maplibre.setWorkerUrl(maplibreWorkerUrl);
        const start = requestRef.current.start;
        const map = new maplibre.Map({
          container: node,
          style: MAP_STYLE_URL,
          center: start
            ? [start.lng, start.lat]
            : requestRef.current.mapCamera
            ? [
                requestRef.current.mapCamera.lng,
                requestRef.current.mapCamera.lat,
              ]
            : [3.0588, 36.7538],
          zoom: requestRef.current.mapCamera?.zoom ?? 8,
          pitch: 0,
          bearing: 0,
          attributionControl: { compact: true },
          cooperativeGestures: true,
          dragRotate: false,
          pitchWithRotate: false,
          touchPitch: false,
          maxPitch: 0,
        });
        mapRef.current = map;

        map.on("load", () => {
          if (cancelled) return;
          map.addSource("area-circles", {
            type: "geojson",
            data: EMPTY,
          });
          map.addLayer({
            id: "area-circles-fill",
            type: "fill",
            source: "area-circles",
            paint: {
              "fill-color": "#8fb4ff",
              "fill-opacity": [
                "case",
                ["==", ["get", "dimmed"], 1],
                0.04,
                0.12,
              ],
            },
          });
          map.addLayer({
            id: "area-circles-line",
            type: "line",
            source: "area-circles",
            filter: ["!=", ["get", "selected"], 1],
            paint: {
              "line-color": "#8fb4ff",
              "line-width": 1.5,
              "line-dasharray": [2, 2],
              "line-opacity": [
                "case",
                ["==", ["get", "dimmed"], 1],
                0.25,
                0.7,
              ],
            },
          });
          map.addLayer({
            id: "area-circles-selected",
            type: "line",
            source: "area-circles",
            filter: ["==", ["get", "selected"], 1],
            paint: {
              "line-color": "#8fb4ff",
              "line-width": 2,
            },
          });
          map.addSource("travel-ring", { type: "geojson", data: EMPTY });
          map.addLayer({
            id: "travel-ring-fill",
            type: "fill",
            source: "travel-ring",
            paint: { "fill-color": "#9aa3b2", "fill-opacity": 0.04 },
          });
          map.addLayer({
            id: "travel-ring-line",
            type: "line",
            source: "travel-ring",
            paint: {
              "line-color": "#9aa3b2",
              "line-width": 1,
              "line-dasharray": [1, 3],
              "line-opacity": 0.55,
            },
          });
          map.addSource("candidate-sites", { type: "geojson", data: EMPTY });
          map.addControl(
            new maplibre.ScaleControl({ maxWidth: 90, unit: "metric" }),
            "bottom-right"
          );
          setStatus("ready");
        });

        map.on("error", () => {
          if (!map.isStyleLoaded()) setStatus("error");
        });

        const markInteraction = () => {
          lastInteraction.current = Date.now();
        };
        map.on("dragstart", markInteraction);
        map.on("zoomstart", markInteraction);
        map.on("click", (event: MapMouseEvent) => {
          const activeMode = modeRef.current;
          if (
            activeMode === "pan" ||
            requestRef.current.status === "frozen"
          ) {
            return;
          }
          markInteraction();
          const { lng, lat } = event.lngLat;
          if (activeMode === "start") {
            void placeStart(lng, lat);
          } else if (activeMode === "area") {
            void placeArea(lng, lat);
          } else if (activeMode === "fixed") {
            void placeFixed(lng, lat);
          }
        });
        map.on("mousemove", (event: MapMouseEvent) => {
          setCursor({ lng: event.lngLat.lng, lat: event.lngLat.lat });
        });
        map.on("moveend", () => {
          window.clearTimeout(cameraTimer.current);
          cameraTimer.current = window.setTimeout(() => {
            const center = map.getCenter();
            update({
              mapCamera: {
                lng: center.lng,
                lat: center.lat,
                zoom: map.getZoom(),
              },
            });
          }, 500);
        });

        return () => {
          cancelled = true;
          window.clearTimeout(cameraTimer.current);
          map.remove();
          mapRef.current = null;
          startMarker.current = null;
          fixedMarker.current = null;
          handleMarker.current = null;
          travelLabel.current = null;
          areaMarkers.current.clear();
        };
      })
      .catch(() => {
        if (!cancelled) setStatus("error");
      });

    return () => {
      cancelled = true;
      mapRef.current?.remove();
      mapRef.current = null;
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [retryKey]);

  async function placeStart(lng: number, lat: number) {
    setPlacing(true);
    const place = await reverseLabel(lat, lng, "start");
    const start: StartLocation = {
      label: place.label,
      lat,
      lng,
      source: "map",
      timeZone: place.timeZone,
    };
    update({ start });
    setPlacing(false);
    setMode(requestRef.current.searchMode === "fixed_site" ? "fixed" : "area");
    notify({ message: S.locations.map.placedStart });
  }

  async function placeArea(lng: number, lat: number) {
    if (requestRef.current.areas.length >= MAX_PREFERRED_AREAS) {
      notify({
        message: fill(S.locations.areaLimit, { max: MAX_PREFERRED_AREAS }),
      });
      return;
    }
    setPlacing(true);
    const place = await reverseLabel(lat, lng, "area");
    const area = makeArea({
      label: place.label,
      lat,
      lng,
      radiusKm: lastRadius.current,
      source: "map",
    });
    update({ areas: [...requestRef.current.areas, area] });
    onSelectArea(area.id);
    setPlacing(false);
    notify({
      message: fill(S.locations.map.placedArea, {
        index: requestRef.current.areas.length + 1,
      }),
    });
  }

  async function placeFixed(lng: number, lat: number) {
    setPlacing(true);
    const place = await reverseLabel(lat, lng, "fixed");
    update({
      fixedSite: { label: place.label, lat, lng },
      searchMode: "fixed_site",
    });
    setPlacing(false);
    notify({ message: S.locations.map.placedFixed });
  }

  // Sync markers, circles and travel ring with the store.
  useEffect(() => {
    const map = mapRef.current;
    const maplibre = moduleRef.current;
    if (!map || !maplibre) return;

    // Starting location marker.
    if (request.start) {
      if (!startMarker.current) {
        const element = document.createElement("button");
        element.type = "button";
        element.className = "obs-map-marker obs-map-marker--start";
        element.setAttribute(
          "aria-label",
          `${S.locations.map.startMarker}: ${request.start.label}`
        );
        element.innerHTML = '<span class="obs-map-marker__dot"></span><span class="obs-map-marker__label"></span>';
        const marker = new maplibre.Marker({
          element,
          draggable: !readOnly,
          anchor: "center",
        })
          .setLngLat([request.start.lng, request.start.lat])
          .addTo(map);
        marker.on("dragend", () => {
          const position = marker.getLngLat();
          void reverseLabel(position.lat, position.lng, "start").then(
            (place) => {
              const current = requestRef.current.start;
              if (!current) return;
              update({
                start: {
                  ...current,
                  label: place.label,
                  lat: position.lat,
                  lng: position.lng,
                  source: "map",
                },
              });
            }
          );
        });
        startMarker.current = marker;
      } else {
        startMarker.current.setLngLat([request.start.lng, request.start.lat]);
        const label = startMarker.current
          .getElement()
          .querySelector(".obs-map-marker__label");
        if (label) label.textContent = request.start.label;
      }
      startMarker.current
        .getElement()
        .setAttribute(
          "aria-label",
          `${S.locations.map.startMarker}: ${request.start.label}`
        );
    } else if (startMarker.current) {
      startMarker.current.remove();
      startMarker.current = null;
    }

    // Preferred area markers.
    const seen = new Set<string>();
    request.areas.forEach((area, index) => {
      seen.add(area.id);
      const existing = areaMarkers.current.get(area.id);
      if (existing) {
        existing.setLngLat([area.lng, area.lat]);
        const label = existing
          .getElement()
          .querySelector(".obs-map-marker__area-label");
        if (label) label.textContent = area.label;
        const badge = existing
          .getElement()
          .querySelector(".obs-map-marker__badge");
        if (badge) badge.textContent = String(index + 1);
        existing
          .getElement()
          .classList.toggle("is-selected", area.id === selectedAreaId);
        existing.getElement().setAttribute(
          "aria-label",
          `Preferred area ${index + 1}, ${area.label}, radius ${area.radiusKm} kilometres`
        );
        existing.getElement().dataset.areaId = area.id;
      } else {
        const element = document.createElement("button");
        element.type = "button";
        element.className = "obs-map-marker obs-map-marker--area";
        element.dataset.areaId = area.id;
        element.setAttribute(
          "aria-label",
          `Preferred area ${index + 1}, ${area.label}, radius ${area.radiusKm} kilometres`
        );
        element.innerHTML = `<span class="obs-map-marker__badge">${index + 1}</span><span class="obs-map-marker__area-label"></span>`;
        element.addEventListener("click", (event) => {
          event.stopPropagation();
          onSelectArea(area.id);
        });
        const label = element.querySelector(".obs-map-marker__area-label");
        if (label) label.textContent = area.label;
        const marker = new maplibre.Marker({
          element,
          draggable: !readOnly,
          anchor: "bottom",
        })
          .setLngLat([area.lng, area.lat])
          .addTo(map);
        marker.on("dragend", () => {
          const position = marker.getLngLat();
          void reverseLabel(position.lat, position.lng, "area", area.id).then(
            (place) => {
              const current = requestRef.current.areas.find(
                (item) => item.id === area.id
              );
              if (!current) return;
              update({
                areas: requestRef.current.areas.map((item) =>
                  item.id === area.id
                    ? {
                        ...current,
                        label: place.label,
                        lat: position.lat,
                        lng: position.lng,
                      }
                    : item
                ),
              });
            }
          );
        });
        areaMarkers.current.set(area.id, marker);
      }
      if (area.id === selectedAreaId) lastRadius.current = area.radiusKm;
    });
    for (const [id, marker] of areaMarkers.current) {
      if (!seen.has(id)) {
        marker.remove();
        areaMarkers.current.delete(id);
      }
    }

    // Fixed observation point.
    if (request.fixedSite) {
      if (!fixedMarker.current) {
        const element = document.createElement("button");
        element.type = "button";
        element.className = "obs-map-marker obs-map-marker--fixed";
        element.setAttribute(
          "aria-label",
          `${S.locations.map.fixedMarker}: ${request.fixedSite.label}`
        );
        element.innerHTML = '<span class="obs-map-marker__cross"></span>';
        fixedMarker.current = new maplibre.Marker({
          element,
          draggable: !readOnly,
          anchor: "center",
        })
          .setLngLat([request.fixedSite.lng, request.fixedSite.lat])
          .addTo(map);
      } else {
        fixedMarker.current.setLngLat([
          request.fixedSite.lng,
          request.fixedSite.lat,
        ]);
      }
    } else if (fixedMarker.current) {
      fixedMarker.current.remove();
      fixedMarker.current = null;
    }

    // Geodesic radius circles.
    const selected = request.areas.find((area) => area.id === selectedAreaId);
    const circleSource = map.getSource("area-circles") as
      | import("maplibre-gl").GeoJSONSource
      | undefined;
    if (circleSource) {
      circleSource.setData(
        circleCollection(
          request.searchMode === "fixed_site"
            ? []
            : request.areas.map((area) =>
                circleFeature(area, area.radiusKm, {
                  id: area.id,
                  selected: area.id === selectedAreaId ? 1 : 0,
                  dimmed:
                    request.searchMode === "anywhere_within_travel_limit"
                      ? 1
                      : 0,
                })
              )
        )
      );
    }

    // Selected area radius handle.
    if (selected && request.searchMode !== "fixed_site") {
      const edge = destinationPoint(selected, selected.radiusKm, 90);
      if (!handleMarker.current) {
        const element = document.createElement("button");
        element.type = "button";
        element.className = "obs-map-handle";
        element.innerHTML = `<span>${Math.round(
          selected.radiusKm
        )} km</span><span aria-hidden="true">↔</span>`;
        element.setAttribute(
          "aria-label",
          `Adjust search radius for ${selected.label}`
        );
        element.addEventListener("keydown", (event) => {
          const key = (event as KeyboardEvent).key;
          let delta = 0;
          if (key === "ArrowRight" || key === "ArrowUp") delta = 1;
          if (key === "ArrowLeft" || key === "ArrowDown") delta = -1;
          if (key === "PageUp") delta = 25;
          if (key === "PageDown") delta = -25;
          if (delta === 0) return;
          event.preventDefault();
          const step = event.shiftKey ? delta * 10 : delta;
          const area = requestRef.current.areas.find(
            (item) => item.id === selectedAreaIdRef.current
          );
          if (!area) return;
          const next = Math.min(200, Math.max(1, area.radiusKm + step));
          update({
            areas: requestRef.current.areas.map((item) =>
              item.id === area.id ? { ...item, radiusKm: next } : item
            ),
          });
        });
        const marker = new maplibre.Marker({
          element,
          draggable: false,
          anchor: "center",
        })
          .setLngLat([edge.lng, edge.lat])
          .addTo(map);
        element.addEventListener("pointerdown", (pointerEvent) => {
          if (requestRef.current.status === "frozen") return;
          pointerEvent.preventDefault();
          pointerEvent.stopPropagation();
          element.setPointerCapture(pointerEvent.pointerId);
          const mapInstance = mapRef.current;
          if (!mapInstance) return;
          const move = (moveEvent: PointerEvent) => {
            const area = requestRef.current.areas.find(
              (item) => item.id === selectedAreaIdRef.current
            );
            if (!area) return;
            const bounds = mapInstance.getContainer().getBoundingClientRect();
            const point = mapInstance.unproject([
              moveEvent.clientX - bounds.left,
              moveEvent.clientY - bounds.top,
            ]);
            const km = Math.min(
              200,
              Math.max(
                1,
                Math.round(
                  distanceKm(area, { lng: point.lng, lat: point.lat })
                )
              )
            );
            update({
              areas: requestRef.current.areas.map((item) =>
                item.id === area.id ? { ...item, radiusKm: km } : item
              ),
            });
          };
          const end = () => {
            window.removeEventListener("pointermove", move);
            window.removeEventListener("pointerup", end);
          };
          window.addEventListener("pointermove", move);
          window.addEventListener("pointerup", end, { once: true });
        });
        handleMarker.current = marker;
      } else {
        handleMarker.current.setLngLat([edge.lng, edge.lat]);
        const element = handleMarker.current.getElement();
        element.style.display = "";
        element.innerHTML = `<span>${Math.round(
          selected.radiusKm
        )} km</span><span aria-hidden="true">↔</span>`;
      }
    } else if (handleMarker.current) {
      handleMarker.current.getElement().style.display = "none";
    }

    // Approximate straight-line travel ring.
    const travelSource = map.getSource("travel-ring") as
      | import("maplibre-gl").GeoJSONSource
      | undefined;
    const travel = request.maxTravelMinutesOneWay;
    if (
      travelSource &&
      request.start &&
      travel &&
      request.searchMode !== "fixed_site"
    ) {
      const mode = request.transport.mode ?? "car";
      const speed = APPROX_AVERAGE_SPEED_KMH[mode];
      const radius = (travel / 60) * speed;
      travelSource.setData(
        circleCollection([
          circleFeature(request.start, radius, { approx: 1 }),
        ])
      );
      const labelPoint = destinationPoint(request.start, radius, 0);
      if (!travelLabel.current) {
        const element = document.createElement("div");
        element.className = "obs-map-ring-label";
        element.textContent = S.locations.map.approxRing;
        travelLabel.current = new maplibre.Marker({
          element,
          anchor: "bottom",
        })
          .setLngLat([labelPoint.lng, labelPoint.lat])
          .addTo(map);
      } else {
        travelLabel.current.setLngLat([labelPoint.lng, labelPoint.lat]);
      }
    } else {
      travelSource?.setData(EMPTY);
      travelLabel.current?.remove();
      travelLabel.current = null;
    }
  }, [
    request.start,
    request.areas,
    request.fixedSite,
    request.searchMode,
    request.maxTravelMinutesOneWay,
    request.transport.mode,
    selectedAreaId,
    status,
    readOnly,
    update,
    onSelectArea,
    notify,
  ]);

  // Night-vision colours for map overlays and basemap.
  useEffect(() => {
    const map = mapRef.current;
    if (!map || status !== "ready") return;
    const line = nightVision ? "#ff6a5a" : "#8fb4ff";
    const fill = nightVision ? "#ff6a5a" : "#8fb4ff";
    try {
      map.setPaintProperty("area-circles-line", "line-color", line);
      map.setPaintProperty("area-circles-selected", "line-color", line);
      map.setPaintProperty("area-circles-fill", "fill-color", fill);
    } catch {
      /* style not ready */
    }
  }, [nightVision, status]);

  // Auto-fit when the first start/area appears, unless the user just panned.
  const autoFitKey = `${request.start?.lng ?? ""},${
    request.start?.lat ?? ""
  },${request.areas.length},${request.searchMode},${request.fixedSite?.lng ?? ""}`;
  useEffect(() => {
    if (status !== "ready") return;
    if (!autoFitInit.current) {
      autoFitInit.current = true;
      if (request.mapCamera) return;
    }
    if (Date.now() - lastInteraction.current < MAP_CAMERA_IDLE_MS) return;
    if (
      !request.start &&
      request.areas.length === 0 &&
      !request.fixedSite
    ) {
      return;
    }
    fitAll(false);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [autoFitKey, status]);

  // Resize after the full-screen transition.
  useEffect(() => {
    const map = mapRef.current;
    if (!map) return;
    const timer = window.setTimeout(() => map.resize(), 260);
    return () => window.clearTimeout(timer);
  }, [expanded]);

  useEffect(() => {
    if (!expanded) {
      previousFocus.current?.focus();
      return;
    }
    previousFocus.current = document.activeElement as HTMLElement;
    const previousOverflow = document.body.style.overflow;
    document.body.style.overflow = "hidden";
    doneRef.current?.focus();
    const onKeyDown = (event: KeyboardEvent) => {
      if (event.key === "Escape") {
        setExpanded(false);
        return;
      }
      if (event.key !== "Tab") return;
      const shell = shellRef.current;
      if (!shell) return;
      const focusable = shell.querySelectorAll<HTMLElement>(
        'button, [href], input, [tabindex]:not([tabindex="-1"])'
      );
      if (focusable.length === 0) return;
      const first = focusable[0];
      const last = focusable[focusable.length - 1];
      if (event.shiftKey && document.activeElement === first) {
        event.preventDefault();
        last.focus();
      } else if (!event.shiftKey && document.activeElement === last) {
        event.preventDefault();
        first.focus();
      }
    };
    document.addEventListener("keydown", onKeyDown);
    return () => {
      document.body.style.overflow = previousOverflow;
      document.removeEventListener("keydown", onKeyDown);
    };
  }, [expanded]);

  useEffect(() => {
    if (!searchQuery.trim()) {
      setSearchResults([]);
      return;
    }
    const controller = new AbortController();
    const timer = window.setTimeout(() => {
      setSearching(true);
      geocodingService
        .search(searchQuery, controller.signal)
        .then((results) => {
          setSearchResults(results);
          setSearching(false);
        })
        .catch(() => setSearching(false));
    }, 250);
    return () => {
      window.clearTimeout(timer);
      controller.abort();
    };
  }, [searchQuery]);

  const selectedArea = request.areas.find(
    (area) => area.id === selectedAreaId
  );
  const removeSelectedArea = () => {
    if (!selectedArea) return;
    const index = requestRef.current.areas.findIndex(
      (area) => area.id === selectedArea.id
    );
    const next = requestRef.current.areas.filter(
      (area) => area.id !== selectedArea.id
    );
    update({ areas: next });
    onSelectArea(next[0]?.id ?? null);
    notify({
      message: fill(S.targets.removed, { name: selectedArea.label }),
      actionLabel: S.targets.undo,
      onAction: () => {
        const restored = [...next];
        restored.splice(Math.max(0, index), 0, selectedArea);
        update({ areas: restored });
      },
    });
  };

  const modeOptions: { value: MapMode; label: string }[] = [
    { value: "start", label: S.locations.map.modes.start },
    ...(request.searchMode !== "fixed_site"
      ? [{ value: "area" as MapMode, label: S.locations.map.modes.area }]
      : []),
    ...(request.searchMode === "fixed_site"
      ? [{ value: "fixed" as MapMode, label: S.locations.map.modes.fixed }]
      : []),
    { value: "pan", label: S.locations.map.modes.pan },
  ];

  const handleSearchSelect = (result: {
    lng: number;
    lat: number;
    label: string;
    timeZone: string;
  }) => {
    flyTo(result.lng, result.lat, 10);
    setSearchQuery("");
    setSearchResults([]);
    const activeMode = modeRef.current;
    if (readOnly) return;
    if (activeMode === "start") {
      update({
        start: {
          label: result.label,
          lat: result.lat,
          lng: result.lng,
          source: "search",
          timeZone: result.timeZone,
        },
      });
      setMode(requestRef.current.searchMode === "fixed_site" ? "fixed" : "area");
      notify({ message: S.locations.map.placedStart });
    } else if (activeMode === "area") {
      if (requestRef.current.areas.length >= MAX_PREFERRED_AREAS) {
        notify({
          message: fill(S.locations.areaLimit, { max: MAX_PREFERRED_AREAS }),
        });
        return;
      }
      const area = makeArea({
        label: result.label,
        lat: result.lat,
        lng: result.lng,
        radiusKm: lastRadius.current,
        source: "search",
      });
      update({ areas: [...requestRef.current.areas, area] });
      onSelectArea(area.id);
      notify({
        message: fill(S.locations.map.placedArea, {
          index: requestRef.current.areas.length + 1,
        }),
      });
    } else if (activeMode === "fixed") {
      update({
        fixedSite: { label: result.label, lat: result.lat, lng: result.lng },
        searchMode: "fixed_site",
      });
      notify({ message: S.locations.map.placedFixed });
    }
  };

  const useMyLocation = () => {
    if (!navigator.geolocation) {
      notify({ message: S.locations.geolocationUnavailable });
      return;
    }
    notify({ message: S.locations.geolocationPending });
    navigator.geolocation.getCurrentPosition(
      (position) => {
        flyTo(position.coords.longitude, position.coords.latitude, 11);
        void reverseLabel(
          position.coords.latitude,
          position.coords.longitude,
          "start"
        ).then((place) => {
          update({
            start: {
              label: place.label,
              lat: position.coords.latitude,
              lng: position.coords.longitude,
              source: "geolocation",
              timeZone: place.timeZone,
            },
          });
        });
      },
      (error) => {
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

  const searchLabel = readOnly || mode === "pan"
    ? "Find a place on the map"
    : { start: "Search for a starting point", area: "Search for an observing area", fixed: "Search for a fixed site" }[mode];

  const onSearchKeyDown = (event: ReactKeyboardEvent<HTMLInputElement>) => {
    if (event.key === "Enter" && searchResults[0]) {
      event.preventDefault();
      handleSearchSelect(searchResults[0]);
    }
  };

  return (
    <div
      className={`obs-map-shell${expanded ? " is-expanded" : ""}${
        nightVision ? " is-night" : ""
      }${mode !== "pan" ? " is-placing" : ""}${
        request.searchMode === "anywhere_within_travel_limit"
          ? " is-areas-dimmed"
          : ""
      }`}
      ref={shellRef}
    >
      {!expanded ? (
        <a className="obs-skip-link" href="#areas-list">
          {S.locations.map.skip}
        </a>
      ) : null}
      <div className="obs-map-tools">
        <div className="obs-map-tools__modes">
          <div
            className="obs-map-modes"
            role="radiogroup"
            aria-label="Map placement mode"
          >
            {modeOptions.map((option) => (
              <button
                key={option.value}
                type="button"
                role="radio"
                aria-checked={mode === option.value}
                disabled={readOnly && option.value !== "pan"}
                className={`obs-map-mode${
                  mode === option.value ? " is-active" : ""
                }`}
                onClick={() => setMode(option.value)}
              >
                {option.label}
              </button>
            ))}
          </div>
          <p className="obs-map__hint">
            {S.locations.map.hints[mode]}
          </p>
          {placing ? (
            <p className="obs-map__placing">{S.locations.map.dragUpdating}</p>
          ) : null}
        </div>
        {expanded ? (
          <button
            type="button"
            className="obs-btn obs-btn--light obs-btn--sm"
            ref={doneRef}
            onClick={() => setExpanded(false)}
          >
            {S.locations.map.done}
          </button>
        ) : (
          <button
            type="button"
            className="obs-map-ctl"
            onClick={() => setExpanded(true)}
            aria-label={S.locations.map.expand}
            title={S.locations.map.expand}
          >
            <Expand size={16} />
          </button>
        )}
        <div className="obs-map-search">
          <SearchIcon size={15} />
          <input
            type="text"
            value={searchQuery}
            placeholder={searchLabel}
            aria-label={searchLabel}
            onChange={(event) => setSearchQuery(event.target.value)}
            onKeyDown={onSearchKeyDown}
          />
          {searchResults.length > 0 ? (
            <ul className="obs-map-search__results">
              {searchResults.map((result) => (
                <li key={result.id}>
                  <button
                    type="button"
                    onClick={() => handleSearchSelect(result)}
                  >
                    {result.label}
                  </button>
                </li>
              ))}
            </ul>
          ) : null}
          {searching ? (
            <span className="obs-map-search__state">...</span>
          ) : null}
        </div>
      </div>
      <div
        className="obs-map"
        role="application"
        aria-label={S.locations.map.application}
        tabIndex={0}
        onKeyDown={(event) => {
          if (event.key === "Escape") setMode("pan");
        }}
      >
        <div id="obs-map-canvas" className="obs-map__canvas" />

        {status !== "ready" ? (
          <div className="obs-map__overlay" role="status">
            {status === "loading" ? (
              <>
                <span className="obs-spinner" aria-hidden="true" />
                <p>{S.locations.map.loading}</p>
              </>
            ) : (
              <>
                <p>{S.locations.map.error}</p>
                <button
                  type="button"
                  className="obs-btn obs-btn--ghost obs-btn--sm"
                  onClick={() => setRetryKey((key) => key + 1)}
                >
                  {S.locations.map.retry}
                </button>
              </>
            )}
          </div>
        ) : null}

        <div className="obs-map__chrome obs-map__chrome--topright">
          <button
            type="button"
            className="obs-map-ctl"
            onClick={useMyLocation}
            disabled={readOnly}
            aria-label={S.locations.useMyLocation}
            title={S.locations.useMyLocation}
          >
            <LocateIcon size={16} />
          </button>
          <button
            type="button"
            className="obs-map-ctl"
            onClick={() => fitAll(true)}
            aria-label={S.locations.map.fitAll}
            title={S.locations.map.fitAll}
          >
            ⤢
          </button>
          <button
            type="button"
            className="obs-map-ctl"
            onClick={resetView}
            aria-label={S.locations.map.resetView}
            title={S.locations.map.resetView}
          >
            ↺
          </button>
          <div className="obs-map-zoom">
            <button
              type="button"
              className="obs-map-ctl"
              onClick={() => mapRef.current?.zoomIn()}
              aria-label={S.locations.map.zoomIn}
            >
              <PlusIcon size={15} />
            </button>
            <button
              type="button"
              className="obs-map-ctl"
              onClick={() => mapRef.current?.zoomOut()}
              aria-label={S.locations.map.zoomOut}
            >
              <MinusIcon size={15} />
            </button>
          </div>

        </div>

        <div className="obs-map__chrome obs-map__chrome--bottomleft">
          {selectedArea && !readOnly ? (
            <button
              type="button"
              className="obs-map-ctl obs-map-remove"
              onClick={removeSelectedArea}
            >
              {S.locations.removeArea}
            </button>
          ) : null}
          <button
            type="button"
            className="obs-map-ctl obs-map-legend__toggle"
            aria-expanded={legendOpen}
            onClick={() => setLegendOpen((value) => !value)}
          >
            {legendOpen ? S.locations.map.hideLegend : S.locations.map.showLegend}
          </button>
          {legendOpen ? (
            <ul className="obs-map-legend">
              <li>
                <span className="obs-legend-swatch obs-legend-swatch--start" />
                {S.locations.legend.start}
              </li>
              <li>
                <span className="obs-legend-swatch obs-legend-swatch--area" />
                {S.locations.legend.area}
              </li>
              <li>
                <span className="obs-legend-swatch obs-legend-swatch--radius" />
                Search radius
              </li>
              <li>
                <span className="obs-legend-swatch obs-legend-swatch--fixed">
                  <CrosshairIcon size={12} />
                </span>
                {S.locations.map.fixedMarker}
              </li>
              <li className="is-muted">
                <span className="obs-legend-swatch obs-legend-swatch--candidate" />
                {S.locations.map.candidate}
                <span className="obs-map-legend__note">
                  {S.locations.map.candidateEmpty}
                </span>
              </li>
              <li>
                <span className="obs-legend-swatch obs-legend-swatch--travel" />
                {S.locations.map.approxRing}
              </li>
            </ul>
          ) : null}
          {cursor ? (
            <p className="obs-map__coords obs-mono obs-tnum">
              {S.locations.map.cursor}: {cursor.lat.toFixed(4)},{" "}
              {cursor.lng.toFixed(4)}
            </p>
          ) : null}
        </div>

        <p className="obs-map__gesture-hint">
          {S.locations.map.scrollHint}
        </p>
        <p className="obs-map__two-finger">
          {S.locations.map.twoFingers}
        </p>
        <div className="visually-hidden" aria-live="polite">
          {selectedArea
            ? fill(S.locations.radiusLive, {
                radius: selectedArea.radiusKm,
              })
            : ""}
        </div>
      </div>
    </div>
  );
}
