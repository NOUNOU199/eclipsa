import { scrollToSection } from "../hooks/useLenis";
import { SECTION_IDS, SECTION_LABELS } from "./sectionIds";

type SectionDotsProps = {
  active: number;
};

export default function SectionDots({ active }: SectionDotsProps) {
  return (
    <nav className="section-dots" aria-label="Page sections">
      {SECTION_IDS.map((id, index) => (
        <button
          key={id}
          type="button"
          className="section-dots__btn"
          aria-label={`Go to ${SECTION_LABELS[index]}`}
          aria-current={active === index ? "true" : undefined}
          onClick={() => scrollToSection(id)}
        >
          <span className="visually-hidden">{SECTION_LABELS[index]}</span>
        </button>
      ))}
    </nav>
  );
}
