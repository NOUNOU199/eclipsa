import { useEffect, useState, type MouseEvent } from "react";
import { BrandLockup } from "./Brand";
import { NightVisionToggle } from "../observation/NightVision";
import { MilkyWayToggle } from "./MilkyWayCursor";
import { scrollToSection } from "../hooks/useLenis";
import { SECTION_IDS } from "./sectionIds";

const NAV_LINKS = [
  { label: "Product", target: "live" },
  { label: "How it works", target: "workflow" },
  { label: "Sky data", target: "compare" },
  { label: "Resources", target: "final" },
  { label: "Overview", target: "hero" },
] as const;

type NavbarProps = {
  activeSection: number;
};

export default function Navbar({ activeSection }: NavbarProps) {
  const [menuOpen, setMenuOpen] = useState(false);
  const activeId = SECTION_IDS[activeSection];

  useEffect(() => {
    if (!menuOpen) return;

    const onKeyDown = (event: KeyboardEvent) => {
      if (event.key === "Escape") setMenuOpen(false);
    };

    window.addEventListener("keydown", onKeyDown);
    return () => window.removeEventListener("keydown", onKeyDown);
  }, [menuOpen]);

  const handleNav = (
    event: MouseEvent<HTMLAnchorElement>,
    target: string
  ) => {
    event.preventDefault();
    setMenuOpen(false);
    scrollToSection(target);
  };

  return (
    <header className="navbar">
      <div className="navbar__inner">
        <a
          className="wordmark"
          href="#hero"
          aria-label="AstroGaze home"
          onClick={(event) => handleNav(event, "hero")}
        >
          <BrandLockup height={22} />
        </a>

        <nav className="navbar__nav" aria-label="Primary">
          {NAV_LINKS.map((link) => {
            const isActive = link.target === activeId;
            return (
              <a
                key={link.label}
                className={`navbar__link${isActive ? " is-active" : ""}`}
                href={`#${link.target}`}
                aria-current={isActive ? "page" : undefined}
                onClick={(event) => handleNav(event, link.target)}
              >
                {link.label}
              </a>
            );
          })}
        </nav>

        <div className="navbar__actions">
          <NightVisionToggle />
          <a
            className="nav-text-link"
            href="#workflow"
            onClick={(event) => handleNav(event, "workflow")}
          >
            Plan a night
          </a>
          <a className="btn btn--ghost btn--sm" href="/signin">
            Sign in
          </a>
          <a className="btn btn--light btn--sm" href="/signup">
            Sign up
          </a>
        </div>

        <NightVisionToggle className="navbar__night-mobile" />
        <button
          type="button"
          className="navbar__toggle"
          aria-label={menuOpen ? "Close menu" : "Open menu"}
          aria-expanded={menuOpen}
          aria-controls="mobile-navigation"
          onClick={() => setMenuOpen((open) => !open)}
        >
          <span />
          <span />
        </button>
      </div>

      {menuOpen ? (
        <nav
          className="navbar__mobile"
          id="mobile-navigation"
          aria-label="Mobile"
        >
          {NAV_LINKS.map((link) => {
            const isActive = link.target === activeId;
            return (
              <a
                key={link.label}
                className={isActive ? "is-active" : undefined}
                href={`#${link.target}`}
                aria-current={isActive ? "page" : undefined}
                onClick={(event) => handleNav(event, link.target)}
              >
                {link.label}
              </a>
            );
          })}
          <a href="#workflow" onClick={(event) => handleNav(event, "workflow")}>
            Plan a night
          </a>
          <MilkyWayToggle />
          <div className="navbar__mobile-actions">
            <a className="btn btn--ghost btn--sm" href="/signin">
              Sign in
            </a>
            <a className="btn btn--light btn--sm" href="/signup">
              Sign up
            </a>
          </div>
        </nav>
      ) : null}
    </header>
  );
}
