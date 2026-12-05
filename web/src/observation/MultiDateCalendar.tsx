import { useMemo, useState, type KeyboardEvent } from "react";
import {
  dateToISO,
  isPastDate,
  isoToDate,
  todayISO,
} from "./time";
import { S } from "./strings";
import { ChevronLeft, ChevronRight } from "lucide-react";

const WEEKDAYS = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"];

function startOfGrid(monthDate: Date): Date {
  const first = new Date(monthDate.getFullYear(), monthDate.getMonth(), 1);
  const day = (first.getDay() + 6) % 7;
  return new Date(first.getFullYear(), first.getMonth(), 1 - day);
}

export function MultiDateCalendar({
  selected,
  onToggle,
  readOnly,
}: {
  selected: string[];
  onToggle: (iso: string) => void;
  readOnly?: boolean;
}) {
  const today = todayISO();
  const initial = selected[0] ? isoToDate(selected[0]) : new Date();
  const [month, setMonth] = useState(
    () => new Date(initial.getFullYear(), initial.getMonth(), 1)
  );
  const [focused, setFocused] = useState<string>(
    selected[0] ?? today
  );

  const days = useMemo(() => {
    const start = startOfGrid(month);
    return Array.from({ length: 42 }, (_, index) => {
      const date = new Date(
        start.getFullYear(),
        start.getMonth(),
        start.getDate() + index
      );
      return date;
    });
  }, [month]);

  const monthLabel = new Intl.DateTimeFormat(undefined, {
    month: "long",
    year: "numeric",
  }).format(month);

  const moveFocus = (iso: string, deltaDays: number) => {
    const date = isoToDate(iso);
    const next = new Date(
      date.getFullYear(),
      date.getMonth(),
      date.getDate() + deltaDays
    );
    const nextISO = dateToISO(next);
    setFocused(nextISO);
    if (
      next.getMonth() !== month.getMonth() ||
      next.getFullYear() !== month.getFullYear()
    ) {
      setMonth(new Date(next.getFullYear(), next.getMonth(), 1));
    }
    window.setTimeout(() => {
      document
        .querySelector<HTMLButtonElement>(`[data-date="${nextISO}"]`)
        ?.focus();
    }, 0);
  };

  const onKeyDown = (event: KeyboardEvent<HTMLButtonElement>) => {
    const deltas: Record<string, number> = {
      ArrowLeft: -1,
      ArrowRight: 1,
      ArrowUp: -7,
      ArrowDown: 7,
    };
    if (event.key in deltas) {
      event.preventDefault();
      moveFocus(focused, deltas[event.key]);
    } else if (event.key === "Home") {
      event.preventDefault();
      const date = isoToDate(focused);
      const offset = (date.getDay() + 6) % 7;
      moveFocus(focused, -offset);
    } else if (event.key === "End") {
      event.preventDefault();
      const date = isoToDate(focused);
      const offset = 6 - ((date.getDay() + 6) % 7);
      moveFocus(focused, offset);
    } else if (event.key === "PageUp") {
      event.preventDefault();
      const date = isoToDate(focused);
      const next = new Date(date.getFullYear(), date.getMonth() - 1, date.getDate());
      setMonth(new Date(next.getFullYear(), next.getMonth(), 1));
      setFocused(dateToISO(next));
    } else if (event.key === "PageDown") {
      event.preventDefault();
      const date = isoToDate(focused);
      const next = new Date(date.getFullYear(), date.getMonth() + 1, date.getDate());
      setMonth(new Date(next.getFullYear(), next.getMonth(), 1));
      setFocused(dateToISO(next));
    }
  };

  return (
    <div className="obs-calendar">
      <div className="obs-calendar__header">
        <button
          type="button"
          className="obs-icon-btn"
          aria-label={S.dates.previousMonth}
          onClick={() =>
            setMonth(
              (current) =>
                new Date(current.getFullYear(), current.getMonth() - 1, 1)
            )
          }
        >
          <ChevronLeft size={17} />
        </button>
        <p className="obs-calendar__month" aria-live="polite">
          {monthLabel}
        </p>
        <button
          type="button"
          className="obs-icon-btn"
          aria-label={S.dates.nextMonth}
          onClick={() =>
            setMonth(
              (current) =>
                new Date(current.getFullYear(), current.getMonth() + 1, 1)
            )
          }
        >
          <ChevronRight size={17} />
        </button>
      </div>

      <div className="obs-calendar__weekdays" aria-hidden="true">
        {WEEKDAYS.map((day) => (
          <span key={day}>{day}</span>
        ))}
      </div>

      <div
        className="obs-calendar__grid"
        role="grid"
        aria-label={S.dates.calendarLabel}
      >
        {days.map((date) => {
          const iso = dateToISO(date);
          const inMonth = date.getMonth() === month.getMonth();
          const isPast = isPastDate(iso);
          const isSelected = selected.includes(iso);
          const isToday = iso === today;
          return (
            <button
              key={iso}
              type="button"
              role="gridcell"
              data-date={iso}
              tabIndex={iso === focused ? 0 : -1}
              aria-label={date.toLocaleDateString(undefined, { dateStyle: "full" })}
              aria-selected={isSelected}
              aria-current={isToday ? "date" : undefined}
              aria-disabled={isPast || readOnly || undefined}
              disabled={isPast || readOnly}
              className={`obs-calendar__day${
                inMonth ? "" : " is-outside"
              }${isSelected ? " is-selected" : ""}${
                isToday ? " is-today" : ""
              }`}
              onClick={() => {
                setFocused(iso);
                onToggle(iso);
              }}
              onFocus={() => setFocused(iso)}
              onKeyDown={(event) => {
                if (event.key === "Enter" || event.key === " ") {
                  event.preventDefault();
                  onToggle(iso);
                } else {
                  onKeyDown(event);
                }
              }}
            >
              <span className="obs-tnum">{date.getDate()}</span>
            </button>
          );
        })}
      </div>
    </div>
  );
}
