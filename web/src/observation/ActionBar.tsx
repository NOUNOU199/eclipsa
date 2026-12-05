import { useEffect, useRef, useState } from "react";
import { useNavigate } from "react-router-dom";
import { useObservation } from "./ObservationContext";
import { draftService } from "../services/draftService";
import { freezeRequest } from "./freeze";
import { goToField } from "./focus";
import type { ValidationIssue } from "./types";
import { S, fill } from "./strings";
import { ArrowRightIcon, CheckIcon } from "./Icons";

export function ActionBar({ issues, onPrevious }: { issues: ValidationIssue[]; onPrevious?: () => void }) {
  const { request, replace, saveNow, saveState, notify, readOnly } =
    useObservation();
  const navigate = useNavigate();
  const [confirmOpen, setConfirmOpen] = useState(false);
  const [freezing, setFreezing] = useState(false);
  const confirmButton = useRef<HTMLButtonElement>(null);
  const previous = useRef<HTMLElement | null>(null);
  const dialogRef = useRef<HTMLDivElement>(null);

  const errors = issues.filter((issue) => issue.severity === "error");

  useEffect(() => {
    const onKey = (event: KeyboardEvent) => {
      if ((event.metaKey || event.ctrlKey) && event.key.toLowerCase() === "s") {
        event.preventDefault();
        void saveNow().then(saved => saved &&
          notify({
            message: S.actions.toastSaved,
            secondaryLabel: S.actions.keepEditing,
            onSecondary: () => undefined,
            actionLabel: S.actions.backToDashboard,
            onAction: () => navigate("/dashboard"),
          })
        );
      }
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [saveNow, notify, navigate]);

  useEffect(() => {
    if (!confirmOpen) {
      previous.current?.focus();
      return;
    }
    previous.current = document.activeElement as HTMLElement;
    confirmButton.current?.focus();
    const onKey = (event: KeyboardEvent) => {
      if (event.key === "Escape") {
        setConfirmOpen(false);
        return;
      }
      if (event.key !== "Tab") return;
      const dialog = dialogRef.current;
      if (!dialog) return;
      const focusable = dialog.querySelectorAll<HTMLElement>(
        'button, [href], input, [tabindex]:not([tabindex="-1"])'
      );
      if (focusable.length === 0) return;
      const first = focusable[0];
      const last = focusable[focusable.length - 1];
      if (event.shiftKey && document.activeElement === first) {
        event.preventDefault();
        last.focus();
      } else if (!event.shiftKey && document.activeElement === last) {
        event.preventDefault();
        first.focus();
      }
    };
    document.addEventListener("keydown", onKey);
    return () => document.removeEventListener("keydown", onKey);
  }, [confirmOpen]);

  const handleSave = async () => {
    if (!(await saveNow())) return;
    notify({
      message: S.actions.toastSaved,
      secondaryLabel: S.actions.keepEditing,
      onSecondary: () => undefined,
      actionLabel: S.actions.backToDashboard,
      onAction: () => navigate("/dashboard"),
    });
  };

  const handleCompare = () => {
    if (errors.length > 0) {
      goToField("review", "issues-list");
      notify({
        message: fill(S.actions.issuesFocus, {
          message: errors[0].message,
        }),
      });
      return;
    }
    setConfirmOpen(true);
  };

  const confirmFreeze = async () => {
    setFreezing(true);
    const frozen = freezeRequest(request);
    try {
      await draftService.save(frozen);
      replace(frozen);
      navigate(`/plan/${frozen.id}/compare`);
    } catch(e) {
      notify({ message: e instanceof Error?e.message:"Unable to save plan" });
      setFreezing(false);
    }
  };

  const duplicate = () => {
    navigate(`/plan/new?duplicate=${request.id}`);
  };

  return (
    <>
      {readOnly ? (
        <div className="obs-frozen-banner" role="status">
          <div>
            <p>
              {fill(S.actions.frozenBanner, {
                date: request.frozenAt
                  ? new Intl.DateTimeFormat(undefined, {
                      dateStyle: "medium",
                      timeStyle: "short",
                    }).format(new Date(request.frozenAt))
                  : "",
              })}
            </p>
            {request.gearSnapshot ? (
              <p className="obs-frozen-banner__snapshot">
                {S.equipment.snapshot}
              </p>
            ) : null}
          </div>
          <div className="obs-frozen-banner__actions">
            <button
              type="button"
              className="obs-btn obs-btn--light obs-btn--sm"
              onClick={() => navigate(`/plan/${request.id}/compare`)}
            >
              View comparison
            </button>
            <button
              type="button"
              className="obs-btn obs-btn--ghost obs-btn--sm"
              onClick={duplicate}
            >
              {S.actions.duplicate}
            </button>
          </div>
        </div>
      ) : (
        <div className="obs-actionbar" role="region" aria-label="Request actions">
          <div className="obs-actionbar__inner">
            <div className="obs-actionbar__group">
              {onPrevious ? (
                <button
                  type="button"
                  className="obs-btn obs-btn--ghost"
                  onClick={onPrevious}
                >
                  Previous
                </button>
              ) : null}
              <button
                type="button"
                className="obs-btn obs-btn--ghost"
                onClick={handleSave}
                disabled={saveState === "saving"}
              >
                {saveState === "saving"
                  ? S.actions.saving
                  : S.actions.saveDraft}
              </button>
            </div>
            <button
              type="button"
              className="obs-btn obs-btn--light obs-actionbar__compare"
              onClick={handleCompare}
            >
              {S.actions.compare}
              <ArrowRightIcon size={16} />
            </button>
          </div>
        </div>
      )}

      {confirmOpen ? (
        <div className="obs-dialog-backdrop" onClick={() => setConfirmOpen(false)}>
          <div
            className="obs-dialog"
            role="dialog"
            aria-modal="true"
            aria-labelledby="compare-dialog-title"
            ref={dialogRef}
            onClick={(event) => event.stopPropagation()}
          >
            <span className="obs-dialog__icon" aria-hidden="true">
              <CheckIcon size={20} />
            </span>
            <h2 className="obs-dialog__title" id="compare-dialog-title">
              {S.actions.compareTitle}
            </h2>
            <p className="obs-dialog__body">{S.actions.compareBody}</p>
            <div className="obs-dialog__actions">
              <button
                type="button"
                className="obs-btn obs-btn--ghost"
                onClick={() => setConfirmOpen(false)}
              >
                {S.actions.cancel}
              </button>
              <button
                type="button"
                className="obs-btn obs-btn--light"
                ref={confirmButton}
                onClick={confirmFreeze}
                disabled={freezing}
              >
                {freezing ? S.actions.saving : S.actions.confirm}
              </button>
            </div>
          </div>
        </div>
      ) : null}
    </>
  );
}
