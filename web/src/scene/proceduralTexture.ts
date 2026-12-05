import {
  CanvasTexture,
  RepeatWrapping,
  SRGBColorSpace,
  type Texture,
} from "three";

function mulberry32(seed: number) {
  let value = seed >>> 0;
  return () => {
    value += 0x6d2b79f5;
    let t = value;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

/**
 * Equirectangular grayscale placeholder used when the WebP textures are
 * missing or fail to decode. Generated once, on demand.
 */
export function createProceduralMoonTexture(size = 1024): Texture {
  const random = mulberry32(20260104);
  const width = size;
  const height = size / 2;
  const canvas = document.createElement("canvas");
  canvas.width = width;
  canvas.height = height;
  const ctx = canvas.getContext("2d");

  if (!ctx) {
    const fallback = new CanvasTexture(canvas);
    fallback.colorSpace = SRGBColorSpace;
    return fallback;
  }

  const base = ctx.createLinearGradient(0, 0, width, height);
  base.addColorStop(0, "#7c7c7c");
  base.addColorStop(0.5, "#9a9a9a");
  base.addColorStop(1, "#6e6e6e");
  ctx.fillStyle = base;
  ctx.fillRect(0, 0, width, height);

  // Broad dark maria.
  for (let index = 0; index < 18; index += 1) {
    const x = random() * width;
    const y = random() * height;
    const radius = (0.06 + random() * 0.16) * width;
    const maria = ctx.createRadialGradient(x, y, radius * 0.1, x, y, radius);
    maria.addColorStop(0, "rgba(38, 38, 38, 0.5)");
    maria.addColorStop(0.6, "rgba(48, 48, 48, 0.24)");
    maria.addColorStop(1, "rgba(48, 48, 48, 0)");
    ctx.fillStyle = maria;
    ctx.beginPath();
    ctx.arc(x, y, radius, 0, Math.PI * 2);
    ctx.fill();
  }

  // Craters with a lit upper-left rim and dark interior.
  for (let index = 0; index < 320; index += 1) {
    const x = random() * width;
    const y = random() * height;
    const radius = 1.5 + Math.pow(random(), 2.4) * width * 0.055;
    const crater = ctx.createRadialGradient(
      x - radius * 0.35,
      y - radius * 0.35,
      radius * 0.08,
      x,
      y,
      radius
    );
    crater.addColorStop(0, "rgba(230, 230, 230, 0.4)");
    crater.addColorStop(0.42, "rgba(128, 128, 128, 0.12)");
    crater.addColorStop(0.72, "rgba(34, 34, 34, 0.28)");
    crater.addColorStop(1, "rgba(34, 34, 34, 0)");
    ctx.fillStyle = crater;
    ctx.beginPath();
    ctx.arc(x, y, radius, 0, Math.PI * 2);
    ctx.fill();
  }

  // Fine grain so bump-less shading still reads as a surface.
  const image = ctx.getImageData(0, 0, width, height);
  const pixels = image.data;
  for (let index = 0; index < pixels.length; index += 4) {
    const grain = (random() - 0.5) * 26;
    pixels[index] = Math.max(0, Math.min(255, pixels[index] + grain));
    pixels[index + 1] = Math.max(0, Math.min(255, pixels[index + 1] + grain));
    pixels[index + 2] = Math.max(0, Math.min(255, pixels[index + 2] + grain));
  }
  ctx.putImageData(image, 0, 0);

  const texture = new CanvasTexture(canvas);
  texture.colorSpace = SRGBColorSpace;
  texture.wrapS = RepeatWrapping;
  texture.needsUpdate = true;
  return texture;
}
