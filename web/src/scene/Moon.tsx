import { useEffect, useMemo, useRef } from "react";
import { useFrame } from "@react-three/fiber";
import { useTexture } from "@react-three/drei";
import gsap from "gsap";
import {
  AdditiveBlending,
  BackSide,
  ClampToEdgeWrapping,
  Color,
  NoColorSpace,
  RepeatWrapping,
  SRGBColorSpace,
  type ColorSpace,
  type DirectionalLight,
  type Group,
  type Mesh,
  type PointLight,
  type Texture,
} from "three";
import { moonState, planetQa } from "./sceneState";
import { createProceduralMoonTexture } from "./proceduralTexture";

type MoonProps = {
  mobile: boolean;
  reducedMotion: boolean;
};

function cloneTexture(source: Texture, colorSpace: ColorSpace): Texture {
  const texture = source.clone();
  texture.colorSpace = colorSpace;
  texture.wrapS = RepeatWrapping;
  texture.wrapT = ClampToEdgeWrapping;
  texture.anisotropy = 8;
  texture.needsUpdate = true;
  return texture;
}

function RimGlow() {
  return (
    <mesh scale={1.035}>
      <sphereGeometry args={[1, 48, 32]} />
      <shaderMaterial
        transparent
        depthWrite={false}
        side={BackSide}
        blending={AdditiveBlending}
        uniforms={{
          uColor: { value: new Color("#9fb4ff") },
          uOpacity: { value: 0.12 },
        }}
        vertexShader={`
          varying vec3 vNormal;
          varying vec3 vView;
          void main() {
            vec4 mvPosition = modelViewMatrix * vec4(position, 1.0);
            vView = normalize(-mvPosition.xyz);
            vNormal = normalize(normalMatrix * normal);
            gl_Position = projectionMatrix * mvPosition;
          }
        `}
        fragmentShader={`
          uniform vec3 uColor;
          uniform float uOpacity;
          varying vec3 vNormal;
          varying vec3 vView;
          void main() {
            float facing = dot(normalize(vNormal), normalize(vView));
            float rim = pow(1.0 - abs(facing), 3.2);
            gl_FragColor = vec4(uColor, rim * uOpacity);
          }
        `}
      />
    </mesh>
  );
}

type MoonBodyProps = {
  colorMap: Texture;
  bumpMap?: Texture;
  mobile: boolean;
  reducedMotion: boolean;
};

function MoonBody({ colorMap, bumpMap, mobile, reducedMotion }: MoonBodyProps) {
  const group = useRef<Group>(null);
  const mesh = useRef<Mesh>(null);
  const directional = useRef<DirectionalLight>(null);
  const point = useRef<PointLight>(null);
  const segments = mobile ? 64 : 128;

  useEffect(() => {
    if (reducedMotion) {
      moonState.intro = 1;
      return;
    }

    moonState.intro = 0;
    const tween = gsap.fromTo(
      moonState,
      { intro: 0 },
      {
        intro: 1,
        duration: 1.6,
        delay: 0.15,
        ease: "power2.out",
      }
    );

    return () => {
      tween.kill();
    };
  }, [reducedMotion]);

  useFrame((state, delta) => {
    const target = moonState;
    const { width, height } = state.size;
    const minSide = Math.min(width, height);

    if (!reducedMotion) {
      const hoverEase = 1 - Math.exp(-delta / 0.2);
      const parallaxEase = 1 - Math.exp(-delta / 0.09);
      target.hover += (target.hoverTarget - target.hover) * hoverEase;
      target.parallaxX +=
        (-target.pointerX * 8 - target.parallaxX) * parallaxEase;
      target.parallaxY +=
        (-target.pointerY * 6 - target.parallaxY) * parallaxEase;
    } else {
      target.hover = 0;
      target.parallaxX = 0;
      target.parallaxY = 0;
    }

    const node = group.current;
    if (node) {
      const radius = (target.diameter * minSide) / 2;
      const baseX = (target.x - 0.5) * width;
      const baseY = -(target.y - 0.5) * height;
      const introOffset = (1 - target.intro) * height * 0.85;
      const positionX = baseX + target.parallaxX;
      const positionY = baseY - introOffset + target.parallaxY;

      node.position.set(positionX, positionY, -600);
      node.scale.setScalar(radius);

      planetQa.width = radius * 2;
      planetQa.height = radius * 2;
      planetQa.x = width / 2 + positionX - radius;
      planetQa.y = height / 2 - positionY - radius;
      planetQa.diameterVmin = (radius * 2) / minSide;
    }

    if (mesh.current && !reducedMotion) {
      mesh.current.rotation.y +=
        delta * target.rotationSpeed * (1 + target.hover * 2);
    }

    if (directional.current) {
      directional.current.intensity = target.lightIntensity * 2.6;
    }

    if (point.current) {
      point.current.intensity = target.lightIntensity * target.hover * 4;
      point.current.position.set(
        target.pointerX * width * 0.38,
        target.pointerY * height * 0.32,
        500
      );
    }

    state.gl.toneMappingExposure = target.exposure * (mobile ? 0.9 : 1);
  });

  return (
    <>
      <ambientLight intensity={0.14} />
      <directionalLight
        ref={directional}
        position={[-5, 4, 6]}
        intensity={2.6}
      />
      <pointLight
        ref={point}
        position={[0, 0, 500]}
        intensity={0}
        color="#dce4ff"
        distance={0}
        decay={0}
      />
      <group ref={group}>
        <mesh ref={mesh} rotation={[0.14, 2.2, 0]}>
          <sphereGeometry args={[1, segments, Math.max(32, segments / 2)]} />
          <meshStandardMaterial
            map={colorMap}
            bumpMap={bumpMap}
            bumpScale={bumpMap ? 0.6 : 0}
            roughness={1}
            metalness={0}
          />
        </mesh>
        <RimGlow />
      </group>
    </>
  );
}

export default function Moon({ mobile, reducedMotion }: MoonProps) {
  const urls = mobile
    ? ["/textures/moon_color_2k.webp"]
    : ["/textures/moon_color_4k.webp", "/textures/moon_height_4k.webp"];

  const textures = useTexture(urls) as Texture[];
  const colorSource = textures[0];
  const bumpSource = textures[1];

  const colorMap = useMemo(
    () => cloneTexture(colorSource, SRGBColorSpace),
    [colorSource]
  );
  const bumpMap = useMemo(() => {
    if (mobile || !bumpSource) return undefined;
    return cloneTexture(bumpSource, NoColorSpace);
  }, [bumpSource, mobile]);

  useEffect(() => {
    return () => {
      colorMap.dispose();
      bumpMap?.dispose();
    };
  }, [colorMap, bumpMap]);

  return (
    <MoonBody
      colorMap={colorMap}
      bumpMap={bumpMap}
      mobile={mobile}
      reducedMotion={reducedMotion}
    />
  );
}

export function MoonProcedural({ mobile, reducedMotion }: MoonProps) {
  const colorMap = useMemo(
    () => createProceduralMoonTexture(mobile ? 512 : 1024),
    [mobile]
  );

  useEffect(() => {
    return () => colorMap.dispose();
  }, [colorMap]);

  return (
    <MoonBody
      colorMap={colorMap}
      mobile={mobile}
      reducedMotion={reducedMotion}
    />
  );
}
