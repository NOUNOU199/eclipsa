import { SECTION_IDS } from "../components/sectionIds";

export type PlanetSectionId = (typeof SECTION_IDS)[number];

export type PlanetKeyframe = {
  diameter: number;
  x: number;
  y: number;
  rotationSpeed: number;
  lightIntensity: number;
  exposure: number;
  redOverlay: number;
  shadeOpacity: number;
  shadeX: number;
  shadeY: number;
};

export type PlanetKeyframeSet = Record<PlanetSectionId, PlanetKeyframe>;

/**
 * One source of truth for the planet choreography. Diameter is a fraction of
 * the viewport's smallest side (vmin). X/Y are normalized viewport positions:
 * 0.5/0.5 is the centre, 1 is the right/bottom edge.
 */
export const PLANET_KEYFRAMES: {
  desktop: PlanetKeyframeSet;
  mobile: PlanetKeyframeSet;
} = {
  desktop: {
    hero: {
      diameter: 0.55,
      x: 0.5,
      y: 0.015,
      rotationSpeed: 0.02,
      lightIntensity: 1,
      exposure: 1,
      redOverlay: 0,
      shadeOpacity: 0.35,
      shadeX: 0.5,
      shadeY: 0.58,
    },
    workflow: {
      diameter: 0.85,
      x: 0.92,
      y: 0.5,
      rotationSpeed: 0.05,
      lightIntensity: 1,
      exposure: 0.97,
      redOverlay: 0,
      shadeOpacity: 0.46,
      shadeX: 0.2,
      shadeY: 0.5,
    },
    compare: {
      diameter: 0.8,
      x: 0.04,
      y: 0.55,
      rotationSpeed: 0.04,
      lightIntensity: 0.82,
      exposure: 0.88,
      redOverlay: 0,
      shadeOpacity: 0.54,
      shadeX: 0.7,
      shadeY: 0.5,
    },
    live: {
      diameter: 0.7,
      x: 0.92,
      y: 0.72,
      rotationSpeed: 0.03,
      lightIntensity: 0.5,
      exposure: 0.78,
      redOverlay: 1,
      shadeOpacity: 0.55,
      shadeX: 0.28,
      shadeY: 0.58,
    },
    final: {
      diameter: 0.6,
      x: 0.5,
      y: 1.16,
      rotationSpeed: 0.02,
      lightIntensity: 0.7,
      exposure: 0.9,
      redOverlay: 0,
      shadeOpacity: 0.5,
      shadeX: 0.5,
      shadeY: 0.42,
    },
  },
  mobile: {
    hero: {
      diameter: 0.7,
      x: 0.5,
      y: -0.04,
      rotationSpeed: 0.02,
      lightIntensity: 0.9,
      exposure: 0.86,
      redOverlay: 0,
      shadeOpacity: 0.5,
      shadeX: 0.5,
      shadeY: 0.58,
    },
    workflow: {
      diameter: 0.66,
      x: 0.84,
      y: -0.05,
      rotationSpeed: 0.045,
      lightIntensity: 0.92,
      exposure: 0.86,
      redOverlay: 0,
      shadeOpacity: 0.55,
      shadeX: 0.5,
      shadeY: 0.5,
    },
    compare: {
      diameter: 0.62,
      x: 0.18,
      y: 0.02,
      rotationSpeed: 0.035,
      lightIntensity: 0.8,
      exposure: 0.84,
      redOverlay: 0,
      shadeOpacity: 0.55,
      shadeX: 0.5,
      shadeY: 0.5,
    },
    live: {
      diameter: 0.62,
      x: 0.84,
      y: 0.08,
      rotationSpeed: 0.03,
      lightIntensity: 0.48,
      exposure: 0.74,
      redOverlay: 1,
      shadeOpacity: 0.56,
      shadeX: 0.42,
      shadeY: 0.56,
    },
    final: {
      diameter: 0.62,
      x: 0.5,
      y: 1.12,
      rotationSpeed: 0.02,
      lightIntensity: 0.68,
      exposure: 0.88,
      redOverlay: 0,
      shadeOpacity: 0.5,
      shadeX: 0.5,
      shadeY: 0.42,
    },
  },
};

export const PLANET_DIAMETER_LIMITS = {
  min: 0.4,
  max: 0.92,
};

/**
 * The final section is taller than the viewport on small screens, so its
 * centre would land at 1.0. Pull the last keyframe forward so the planet is
 * already low and calm before the CTA is fully centred.
 */
export const PLANET_KEYFRAME_OVERRIDES: Partial<
  Record<PlanetSectionId, number>
> = {
  final: 0.9,
};
