# AstroGaze rules
- Stack: React + TypeScript + Vite, Three.js via @react-three/fiber and drei, GSAP ScrollTrigger, Lenis. Plain CSS (no Tailwind).
- Design: near-black #0A0B10, text #FFFFFF, secondary #8A8A8A, borders #2A2A2A, rim glow #9FB4FF at low opacity. Font: Inter Variable. Pill buttons, 16px card radius, 1px borders. Grayscale only, except the night-mode section which uses a faint deep red.
- No emojis, no stock photos, no neon gradients.
- All text is real HTML (never inside the canvas).
- Respect prefers-reduced-motion. Never crash if WebGL is unavailable.
- After every phase run `npm run build` and fix all errors before continuing.
