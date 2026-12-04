import { useEffect, useMemo, useRef } from "react";
import { useFrame } from "@react-three/fiber";
import {
  AdditiveBlending,
  BufferGeometry,
  Float32BufferAttribute,
  type Points,
} from "three";

type StarfieldProps = {
  reducedMotion: boolean;
};

function createRandom(seed: number) {
  let value = seed >>> 0;
  return () => {
    value += 0x6d2b79f5;
    let t = value;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

export default function Starfield({ reducedMotion }: StarfieldProps) {
  const points = useRef<Points>(null);

  const geometry = useMemo(() => {
    const count = 1500;
    const random = createRandom(20260104);
    const positions = new Float32Array(count * 3);
    const sizes = new Float32Array(count);
    const alphas = new Float32Array(count);

    for (let index = 0; index < count; index += 1) {
      positions[index * 3] = random() * 2 - 1;
      positions[index * 3 + 1] = random() * 2 - 1;
      positions[index * 3 + 2] = 0;

      sizes[index] = 0.4 + random() * 1.4;
      alphas[index] = 0.16 + random() * 0.74;
    }

    const buffer = new BufferGeometry();
    buffer.setAttribute("position", new Float32BufferAttribute(positions, 3));
    buffer.setAttribute("aSize", new Float32BufferAttribute(sizes, 1));
    buffer.setAttribute("aAlpha", new Float32BufferAttribute(alphas, 1));
    return buffer;
  }, []);

  useEffect(() => {
    return () => geometry.dispose();
  }, [geometry]);

  useFrame((state) => {
    const node = points.current;
    if (!node) return;

    node.scale.setScalar(Math.max(state.size.width, state.size.height) * 0.8);
    node.position.z = -1400;

    if (!reducedMotion) {
      const time = state.clock.elapsedTime;
      node.position.x = Math.sin(time * 0.02) * 7;
      node.position.y = Math.cos(time * 0.015) * 5;
      node.rotation.z = Math.sin(time * 0.008) * 0.008;
    }
  });

  return (
    <points ref={points} geometry={geometry} frustumCulled={false} position={[0, 0, -1400]}>
      <shaderMaterial
        transparent
        depthWrite={false}
        blending={AdditiveBlending}
        vertexShader={`
          attribute float aSize;
          attribute float aAlpha;
          varying float vAlpha;
          void main() {
            vAlpha = aAlpha;
            vec4 mvPosition = modelViewMatrix * vec4(position, 1.0);
            gl_PointSize = clamp(aSize * 1.6, 1.0, 3.0);
            gl_Position = projectionMatrix * mvPosition;
          }
        `}
        fragmentShader={`
          varying float vAlpha;
          void main() {
            vec2 coord = gl_PointCoord - 0.5;
            float distanceToCenter = length(coord);
            float mask = 1.0 - smoothstep(0.12, 0.5, distanceToCenter);
            float alpha = mask * vAlpha;
            if (alpha < 0.01) discard;
            gl_FragColor = vec4(vec3(0.82, 0.86, 1.0), alpha);
          }
        `}
      />
    </points>
  );
}
