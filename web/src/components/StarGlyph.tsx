type StarGlyphProps = {
  size?: number;
  className?: string;
};

export default function StarGlyph({ size = 12, className }: StarGlyphProps) {
  return (
    <svg
      className={className}
      width={size}
      height={size}
      viewBox="0 0 16 16"
      fill="none"
      aria-hidden="true"
      focusable="false"
    >
      <path
        d="M8 0.5 9.55 6.45 15.5 8 9.55 9.55 8 15.5 6.45 9.55 0.5 8 6.45 6.45 8 0.5Z"
        fill="currentColor"
      />
    </svg>
  );
}
