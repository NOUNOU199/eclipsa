import type { ReactNode } from "react";
import { ChevronDown } from "lucide-react";
import "../styles/disclosure.css";

export default function Disclosure({
  label,
  children,
  className = "",
}: {
  label: string;
  children: ReactNode;
  className?: string;
}) {
  return (
    <details className={`ui-disclosure ${className}`.trim()}>
      <summary>
        <span>{label}</span>
        <ChevronDown size={16} aria-hidden="true" />
      </summary>
      <div className="ui-disclosure__body">{children}</div>
    </details>
  );
}
