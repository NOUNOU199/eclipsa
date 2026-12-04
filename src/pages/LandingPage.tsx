import { useRef } from "react";
import Navbar from "../components/Navbar";
import SectionDots from "../components/SectionDots";
import { SECTION_IDS } from "../components/sectionIds";
import LoadingOverlay from "../components/LoadingOverlay";
import SceneStage from "../components/SceneStage";
import { MilkyWayCursor } from "../components/MilkyWayCursor";
import Hero from "../sections/Hero";
import Workflow from "../sections/Workflow";
import Compare from "../sections/Compare";
import LiveField from "../sections/LiveField";
import Final from "../sections/Final";
import { useReducedMotion } from "../hooks/useReducedMotion";
import { useMediaQuery } from "../hooks/useMediaQuery";
import { useLenis } from "../hooks/useLenis";
import { useMoonChoreography } from "../hooks/useMoonChoreography";
import { useActiveSection } from "../hooks/useActiveSection";

export default function LandingPage() {
  const reducedMotion = useReducedMotion();
  const compactPlanet = useMediaQuery("(max-width: 1000px)");
  const mainRef = useRef<HTMLElement>(null);
  const overlayRef = useRef<HTMLDivElement>(null);
  const dimRef = useRef<HTMLDivElement>(null);

  useLenis(reducedMotion);
  useMoonChoreography(
    mainRef,
    overlayRef,
    dimRef,
    reducedMotion,
    compactPlanet
  );
  const activeSection = useActiveSection(SECTION_IDS);

  return (
    <>
      <LoadingOverlay reducedMotion={reducedMotion} />
      <SceneStage
        reducedMotion={reducedMotion}
        overlayRef={overlayRef}
        dimRef={dimRef}
      />
      <MilkyWayCursor />
      <Navbar activeSection={activeSection} />
      <SectionDots active={activeSection} />

      <main id="main" className="page" ref={mainRef}>
        <Hero reducedMotion={reducedMotion} />
        <Workflow reducedMotion={reducedMotion} />
        <Compare reducedMotion={reducedMotion} />
        <LiveField reducedMotion={reducedMotion} />
        <Final reducedMotion={reducedMotion} />
      </main>
    </>
  );
}
