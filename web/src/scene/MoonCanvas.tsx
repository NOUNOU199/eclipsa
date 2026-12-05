import { Component, Suspense, type ReactNode } from "react";
import { Canvas } from "@react-three/fiber";
import { OrthographicCamera } from "@react-three/drei";
import Moon, { MoonProcedural } from "./Moon";
import Starfield from "./Starfield";
import { useDocumentVisibility } from "../hooks/useDocumentVisibility";
import { useIsMobile, useReducedMotion } from "../hooks/useReducedMotion";
import { usePointerState } from "../hooks/usePointerState";
import { useWebGLSupport } from "../hooks/useWebGLSupport";

type BoundaryProps = {
  children: ReactNode;
  fallback: ReactNode;
};

type BoundaryState = {
  hasError: boolean;
};

class SceneErrorBoundary extends Component<BoundaryProps, BoundaryState> {
  state: BoundaryState = { hasError: false };

  static getDerivedStateFromError(): BoundaryState {
    return { hasError: true };
  }

  render() {
    return this.state.hasError ? this.props.fallback : this.props.children;
  }
}

function CssMoonFallback() {
  return (
    <div className="css-moon-layer" aria-hidden="true">
      <div className="css-moon" />
    </div>
  );
}

export default function MoonCanvas() {
  const webgl = useWebGLSupport();
  const mobile = useIsMobile();
  const reducedMotion = useReducedMotion();
  const hidden = useDocumentVisibility();

  usePointerState(reducedMotion);

  if (!webgl) {
    return <CssMoonFallback />;
  }

  return (
    <div className="moon-layer" aria-hidden="true">
      <Canvas
        dpr={[1, 1.5]}
        frameloop={hidden ? "never" : "always"}
        camera={{ position: [0, 0, 6], near: 0.1, far: 5000 }}
        gl={{
          antialias: true,
          alpha: false,
          powerPreference: "high-performance",
        }}
        onCreated={({ gl }) => {
          gl.setClearColor("#0a0b10", 1);
        }}
      >
        <color attach="background" args={["#0a0b10"]} />
        <OrthographicCamera makeDefault position={[0, 0, 6]} near={0.1} far={5000} />
        <Suspense fallback={null}>
          <SceneErrorBoundary
            fallback={
              <MoonProcedural mobile={mobile} reducedMotion={reducedMotion} />
            }
          >
            <Moon mobile={mobile} reducedMotion={reducedMotion} />
          </SceneErrorBoundary>
        </Suspense>
        <Starfield reducedMotion={reducedMotion} />
      </Canvas>
    </div>
  );
}
