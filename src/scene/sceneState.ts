export type MoonState = {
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
  intro: number;
  pointerX: number;
  pointerY: number;
  parallaxX: number;
  parallaxY: number;
  hover: number;
  hoverTarget: number;
};

export const moonState: MoonState = {
  diameter: 0.55,
  x: 0.5,
  y: 0.015,
  rotationSpeed: 0.02,
  lightIntensity: 1,
  exposure: 1,
  redOverlay: 0,
  shadeOpacity: 0.3,
  shadeX: 0.5,
  shadeY: 0.58,
  intro: 0,
  pointerX: 0,
  pointerY: 0,
  parallaxX: 0,
  parallaxY: 0,
  hover: 0,
  hoverTarget: 0,
};

/**
 * Read-only geometry used by the QA probe. Updated by the render loop only
 * when the page is opened with ?qa=1.
 */
export const planetQa = {
  x: 0,
  y: 0,
  width: 0,
  height: 0,
  diameterVmin: 0,
};

export type { PlanetKeyframe, PlanetSectionId } from "./choreography";
