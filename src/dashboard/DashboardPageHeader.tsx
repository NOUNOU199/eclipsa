import type { ReactNode } from "react";

type DashboardPageHeaderProps = {
  eyebrow: string;
  title: string;
  description: string;
  actions?: ReactNode;
};

export default function DashboardPageHeader({
  eyebrow,
  title,
  description,
  actions,
}: DashboardPageHeaderProps) {
  return (
    <header className="dash-header dash-header--page" data-anim="header">
      <div className="dash-header__intro">
        <p className="dash-header__eyebrow dash-eyebrow">{eyebrow}</p>
        <h1 className="dash-header__title">{title}</h1>
        <p className="dash-header__subtitle">{description}</p>
      </div>
      {actions ? <div className="dash-header__actions">{actions}</div> : null}
    </header>
  );
}
