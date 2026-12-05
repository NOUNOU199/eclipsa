import { useRef } from "react";
import { useSectionReveal } from "../hooks/useSectionReveal";
import { useStaggerReveal } from "../hooks/useStaggerReveal";

const STEPS = [
  {
    number: "01",
    title: "Describe the observation",
    copy: "Night, targets, gear and travel limits.",
  },
  {
    number: "02",
    title: "Compare site schedules",
    copy: "A full plan tested at every site.",
  },
  {
    number: "03",
    title: "Travel and set up",
    copy: "Confirm arrival, then tap Ready.",
  },
  {
    number: "04",
    title: "Use the live field screen",
    copy: "Now and Next, pointing, conditions.",
  },
  {
    number: "05",
    title: "Replan remaining targets",
    copy: "Delays or clouds trigger a proposal you approve.",
  },
  {
    number: "06",
    title: "Finish and review",
    copy: "The original plan next to what you actually saw.",
  },
] as const;

type WorkflowProps = {
  reducedMotion: boolean;
};

export default function Workflow({ reducedMotion }: WorkflowProps) {
  const contentRef = useRef<HTMLDivElement>(null);
  const gridRef = useRef<HTMLOListElement>(null);
  useSectionReveal(contentRef, reducedMotion);
  useStaggerReveal(gridRef, reducedMotion, ".workflow-item");

  return (
    <section
      id="workflow"
      className="section section--tall section--workflow"
      aria-labelledby="workflow-title"
    >
      <div className="section__inner workflow__inner" ref={contentRef}>
        <p className="section-eyebrow">Workflow</p>
        <h2 id="workflow-title" className="section-heading">
          One workflow, from sofa to sky
        </h2>
        <ol className="workflow__grid" ref={gridRef}>
          {STEPS.map((step) => (
            <li className="workflow-item" key={step.number}>
              <span className="workflow-item__num">{step.number}</span>
              <h3 className="workflow-item__title">{step.title}</h3>
              <p className="workflow-item__copy">{step.copy}</p>
            </li>
          ))}
        </ol>
      </div>
    </section>
  );
}
