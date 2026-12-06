// Generated from the AstroGaze brand geometry (see DESIGN.md, "Brand mark").
// Source SVGs: web/public/brand/. Edit the generator, not this file.
type BrandProps = { height?: number; className?: string; title?: string };

export function BrandLockup({ height = 22, className, title }: BrandProps) {
  const width = (height * 253.2) / 40;
  return (
    <svg className={["brand", "brand--lockup", className].filter(Boolean).join(" ")} width={width} height={height}
      viewBox="0 0 253.2 40" role={title ? "img" : undefined} aria-label={title} aria-hidden={title ? undefined : true} focusable="false">
      <path d="M3 24 C11 10.6 37 10.6 45 24 C37 37.4 11 37.4 3 24 Z" fill="none" stroke="currentColor" strokeWidth="3.2" strokeLinejoin="round"/><circle cx="24" cy="24" r="6.6" fill="none" stroke="currentColor" strokeWidth="3.2"/><path d="M24 19.4 Q24.8 23.2 28.6 24 Q24.8 24.8 24 28.6 Q23.2 24.8 19.4 24 Q23.2 23.2 24 19.4 Z" fill="currentColor"/><path d="M34 2.0 Q34.756 5.444 38.2 6.2 Q34.756 6.956 34 10.4 Q33.244 6.956 29.8 6.2 Q33.244 5.444 34 2.0 Z" fill="currentColor"/><circle cx="11" cy="9" r="1.5" fill="currentColor"/><g fill="none" stroke="currentColor" strokeWidth="3.2" strokeLinecap="round" strokeLinejoin="round"><path transform="translate(62.00 14)" d="M0 20 L8 0 L16 20 M3.4 13.2 H12.6"/><path transform="translate(84.40 14)" d="M12.6 3.6 C11.4 1.3 9.4 0 6.6 0 C3.1 0 0.6 2.1 0.6 5.2 C0.6 8.4 3.2 9.3 6.6 10.1 C10.1 10.9 12.8 12 12.8 15 C12.8 18.1 10.2 20 6.6 20 C3.6 20 1.3 18.6 0.2 16.2"/><path transform="translate(103.80 14)" d="M0 0 H14 M7 0 V20"/><path transform="translate(124.20 14)" d="M0 20 V0 H7 C10.4 0 12.6 2.4 12.6 6 C12.6 9.6 10.4 12 7 12 H0 M7.4 12 L13.5 20"/><path transform="translate(144.10 14)" d="M10 0 C15.5 0 20 4.5 20 10 C20 15.5 15.5 20 10 20 C4.5 20 0 15.5 0 10 C0 4.5 4.5 0 10 0 Z"/><path transform="translate(170.50 14)" d="M18.4 4.6 C16.6 1.8 13.6 0 10 0 C4.5 0 0 4.5 0 10 C0 15.5 4.5 20 10 20 C15.4 20 19.5 16.1 19.5 10.8 H11"/><path transform="translate(196.40 14)" d="M0 20 L8 0 L16 20 M3.4 13.2 H12.6"/><path transform="translate(218.80 14)" d="M0.4 0 H14 L0 20 H13.6"/><path transform="translate(239.20 14)" d="M12 0 H0 V20 H12 M0 10 H10.2"/></g>
    </svg>
  );
}

export function BrandMark({ height = 24, className, title }: BrandProps) {
  const small = height < 24;
  return (
    <svg className={["brand", "brand--mark", className].filter(Boolean).join(" ")} width={(height * 48) / 40} height={height}
      viewBox={small ? "0 4 48 40" : "0 0 48 40"} role={title ? "img" : undefined} aria-label={title} aria-hidden={title ? undefined : true} focusable="false">
      {small ? (<><path d="M3 24 C11 10.6 37 10.6 45 24 C37 37.4 11 37.4 3 24 Z" fill="none" stroke="currentColor" strokeWidth="3.8" strokeLinejoin="round"/><path d="M24 17.6 Q25.152 22.848 30.4 24 Q25.152 25.152 24 30.4 Q22.848 25.152 17.6 24 Q22.848 22.848 24 17.6 Z" fill="currentColor"/></>) : (<><path d="M3 24 C11 10.6 37 10.6 45 24 C37 37.4 11 37.4 3 24 Z" fill="none" stroke="currentColor" strokeWidth="3.2" strokeLinejoin="round"/><circle cx="24" cy="24" r="6.6" fill="none" stroke="currentColor" strokeWidth="3.2"/><path d="M24 19.4 Q24.8 23.2 28.6 24 Q24.8 24.8 24 28.6 Q23.2 24.8 19.4 24 Q23.2 23.2 24 19.4 Z" fill="currentColor"/><path d="M34 2.0 Q34.756 5.444 38.2 6.2 Q34.756 6.956 34 10.4 Q33.244 6.956 29.8 6.2 Q33.244 5.444 34 2.0 Z" fill="currentColor"/><circle cx="11" cy="9" r="1.5" fill="currentColor"/></>)}
    </svg>
  );
}
