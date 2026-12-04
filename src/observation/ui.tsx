import {
  useId,
  useState,
  type ReactNode,
} from "react";
import { ChevronDownIcon, InfoIcon } from "./Icons";

export function SectionCard({
  id,
  number,
  title,
  helper,
  children,
  className = "",
}: {
  id: string;
  number: string;
  title: string;
  helper?: string;
  children: ReactNode;
  className?: string;
}) {
  const headingId = `${id}-heading`;
  return (
    <section
      className={`obs-card ${className}`.trim()}
      id={id}
      aria-labelledby={headingId}
      data-section={id}
    >
      <header className="obs-card__header">
        <span className="obs-card__number" aria-hidden="true">
          {number}
        </span>
        <div>
          <h2 className="obs-card__title" id={headingId}>
            {title}
          </h2>
          {helper ? <p className="obs-card__helper">{helper}</p> : null}
        </div>
      </header>
      <div className="obs-card__body">{children}</div>
    </section>
  );
}

export function Field({
  label,
  htmlFor,
  hint,
  error,
  children,
  optional,
  className = "",
}: {
  label: string;
  htmlFor?: string;
  hint?: string;
  error?: string;
  children: ReactNode;
  optional?: boolean;
  className?: string;
}) {
  return (
    <div className={`obs-field ${className}`.trim()}>
      <div className="obs-field__top">
        <label className="obs-label" htmlFor={htmlFor}>
          {label}
          {optional ? <span className="obs-label__optional">Optional</span> : null}
        </label>
      </div>
      {children}
      {hint ? <p className="obs-hint">{hint}</p> : null}
      {error ? (
        <p className="obs-error-text" role="alert">
          {error}
        </p>
      ) : null}
    </div>
  );
}

export type SegmentedOption<T extends string> = {
  value: T;
  label: string;
  icon?: ReactNode;
};

export function Segmented<T extends string>({
  label,
  options,
  value,
  onChange,
  name,
  disabled,
  className = "",
}: {
  label: string;
  options: SegmentedOption<T>[];
  value: T | null;
  onChange: (value: T) => void;
  name: string;
  disabled?: boolean;
  className?: string;
}) {
  const groupId = useId();
  return (
    <div
      className={`obs-segmented ${className}`.trim()}
      role="radiogroup"
      aria-label={label}
    >
      {options.map((option) => {
        const id = `${groupId}-${option.value}`;
        const selected = value === option.value;
        return (
          <label
            key={option.value}
            className={`obs-segmented__item${selected ? " is-selected" : ""}`}
            htmlFor={id}
          >
            <input
              id={id}
              type="radio"
              name={name}
              value={option.value}
              checked={selected}
              disabled={disabled}
              onChange={() => onChange(option.value)}
            />
            {option.icon ? (
              <span className="obs-segmented__icon" aria-hidden="true">
                {option.icon}
              </span>
            ) : null}
            <span>{option.label}</span>
          </label>
        );
      })}
    </div>
  );
}

export function UnknownButton({
  active,
  onClick,
  label = "I don't know",
}: {
  active: boolean;
  onClick: () => void;
  label?: string;
}) {
  return (
    <button
      type="button"
      className={`obs-unknown${active ? " is-active" : ""}`}
      aria-pressed={active}
      onClick={onClick}
    >
      <span className="obs-unknown__mark" aria-hidden="true" />
      {active ? "Unknown" : label}
    </button>
  );
}

export function InfoNote({
  children,
  tone = "info",
  icon = true,
}: {
  children: ReactNode;
  tone?: "info" | "warning";
  icon?: boolean;
}) {
  return (
    <p className={`obs-note obs-note--${tone}`}>
      {icon ? (
        <InfoIcon className="obs-note__icon" size={15} />
      ) : null}
      <span>{children}</span>
    </p>
  );
}

export function Accordion({
  title,
  children,
  defaultOpen = false,
  id,
}: {
  title: string;
  children: ReactNode;
  defaultOpen?: boolean;
  id?: string;
}) {
  const [open, setOpen] = useState(defaultOpen);
  const contentId = useId();
  return (
    <div className={`obs-accordion${open ? " is-open" : ""}`} id={id}>
      <button
        type="button"
        className="obs-accordion__trigger"
        aria-expanded={open}
        aria-controls={contentId}
        onClick={() => setOpen((value) => !value)}
      >
        <span>{title}</span>
        <ChevronDownIcon className="obs-accordion__chevron" size={16} />
      </button>
      <div className="obs-accordion__panel" id={contentId} hidden={!open}>
        <div className="obs-accordion__inner">{children}</div>
      </div>
    </div>
  );
}

export function StatusDot({ status }: { status: string }) {
  return (
    <span
      className={`obs-status-dot obs-status-dot--${status}`}
      aria-hidden="true"
    />
  );
}
