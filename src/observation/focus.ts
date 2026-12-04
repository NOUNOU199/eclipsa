export function goToField(sectionId: string, fieldPath?: string) {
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
