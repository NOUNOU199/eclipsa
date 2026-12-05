export const STEP_NAVIGATE_EVENT = "astrogaze:go-to-step";

/**
 * Navigate to a step/field. In the wizard only one section is mounted, so we
 * first announce the target step; the wizard switches to it, then the focus
 * pass below finds the field once it has rendered.
 */
export function goToField(sectionId: string, fieldPath?: string) {
  if (typeof window !== "undefined") {
    window.dispatchEvent(
      new CustomEvent(STEP_NAVIGATE_EVENT, { detail: { section: sectionId } })
    );
  }
  const section = document.getElementById(sectionId);
  section?.scrollIntoView({ behavior: "smooth", block: "start" });
  if (!fieldPath) return;
  window.setTimeout(() => {
    const target = document.getElementById(fieldPath);
    if (!target) return;
    target.scrollIntoView({ behavior: "smooth", block: "center" });
    if (
      target instanceof HTMLInputElement ||
      target instanceof HTMLTextAreaElement ||
      target instanceof HTMLSelectElement ||
      target instanceof HTMLButtonElement
    ) {
      target.focus({ preventScroll: true });
    } else if (target instanceof HTMLElement) {
      target.focus({ preventScroll: true });
    }
  }, 400);
}
