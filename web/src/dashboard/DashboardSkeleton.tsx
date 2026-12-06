import { NightVisionToggle } from "../observation/NightVision";

function SkeletonBlock({ className = "" }: { className?: string }) {
  return <div className={`dash-skeleton__block ${className}`.trim()} />;
}

export default function DashboardSkeleton() {
  return (
    <div className="dashboard">
      <div className="dash-fallback-tools"><NightVisionToggle /></div>
      <div className="dash-shell dash-shell--loading" aria-busy="true">
        <aside className="dash-sidebar dash-sidebar--loading" aria-hidden="true">
          <SkeletonBlock className="dash-skeleton__brand" />
          <SkeletonBlock className="dash-skeleton__cta" />
          <div className="dash-skeleton__nav">
            {Array.from({ length: 4 }, (_, index) => (
              <SkeletonBlock className="dash-skeleton__nav-item" key={index} />
            ))}
          </div>
          <SkeletonBlock className="dash-skeleton__profile" />
        </aside>

        <div className="dash-main" aria-hidden="true">
          <div className="dash-skeleton__header">
            <SkeletonBlock className="dash-skeleton__eyebrow" />
            <SkeletonBlock className="dash-skeleton__title" />
            <SkeletonBlock className="dash-skeleton__subtitle" />
          </div>
          <div className="dash-grid">
            <SkeletonBlock className="dash-skeleton__feature" />
            <SkeletonBlock className="dash-skeleton__panel dash-skeleton__panel--session" />
            <SkeletonBlock className="dash-skeleton__panel dash-skeleton__panel--saved" />
            <SkeletonBlock className="dash-skeleton__panel dash-skeleton__panel--trip" />
            <SkeletonBlock className="dash-skeleton__panel dash-skeleton__panel--feed" />
          </div>
        </div>
      </div>
    </div>
  );
}
