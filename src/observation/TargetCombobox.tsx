import {
  useCallback,
  useEffect,
  useId,
  useRef,
  useState,
  type KeyboardEvent,
} from "react";
import { catalogueService } from "../services/catalogueService";
import {
  BROWSE_PAGE_SIZE,
  MIN_QUERY_LENGTH,
  SEARCH_DEBOUNCE_MS,
  FEATURE_CATALOGUE_AUTOCOMPLETE,
} from "../config/features";
import type {
  CatalogueObject,
  CategoryFilter,
} from "./types";
import { S, fill } from "./strings";
import { CATEGORY_LABELS } from "./defaults";
import { CategoryIcon, CheckIcon, CloseIcon, SearchIcon } from "./Icons";

const CATEGORY_ORDER: CategoryFilter[] = [
  "all",
  "planet",
  "moon",
  "nebula",
  "galaxy",
  "cluster",
  "star",
  "constellation",
  "other",
];

function Highlight({ text, query }: { text: string; query: string }) {
  const trimmed = query.trim();
  if (!trimmed) return <>{text}</>;
  const index = text.toLowerCase().indexOf(trimmed.toLowerCase());
  if (index < 0) return <>{text}</>;
  return (
    <>
      {text.slice(0, index)}
      <mark>{text.slice(index, index + trimmed.length)}</mark>
      {text.slice(index + trimmed.length)}
    </>
  );
}

export function TargetCombobox({
  category,
  onCategoryChange,
  onAdd,
  isAdded,
}: {
  category: CategoryFilter;
  onCategoryChange: (category: CategoryFilter) => void;
  onAdd: (object: CatalogueObject) => void;
  isAdded: (object: CatalogueObject) => boolean;
}) {
  const [query, setQuery] = useState("");
  const [open, setOpen] = useState(false);
  const [results, setResults] = useState<CatalogueObject[]>([]);
  const [total, setTotal] = useState(0);
  const [page, setPage] = useState(0);
  const [hasMore, setHasMore] = useState(false);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState(false);
  const [retryKey, setRetryKey] = useState(0);
  const [activeIndex, setActiveIndex] = useState(-1);

  const inputRef = useRef<HTMLInputElement>(null);
  const popoverRef = useRef<HTMLDivElement>(null);
  const abortRef = useRef<AbortController | null>(null);
  const listboxId = useId();
  const categoryId = useId();

  const browsing = query.trim().length === 0;

  useEffect(() => {
    if (!FEATURE_CATALOGUE_AUTOCOMPLETE) return;
    if (!open) return;
    if (!browsing && query.trim().length < MIN_QUERY_LENGTH) return;

    const controller = new AbortController();
    abortRef.current?.abort();
    abortRef.current = controller;
    setLoading(true);
    setError(false);

    const timer = window.setTimeout(async () => {
      try {
        if (browsing) {
          const result = await catalogueService.browse(
            category,
            page,
            BROWSE_PAGE_SIZE
          );
          if (controller.signal.aborted) return;
          setResults((current) =>
            page === 0 ? result.items : [...current, ...result.items]
          );
          setTotal(result.total);
          setHasMore(result.hasMore);
        } else {
          const result = await catalogueService.search({
            query,
            category,
            limit: 7,
            signal: controller.signal,
          });
          if (controller.signal.aborted) return;
          setResults(result.items);
          setTotal(result.total);
          setHasMore(false);
        }
        setActiveIndex(-1);
        setLoading(false);
      } catch (caught) {
        if (controller.signal.aborted) return;
        if ((caught as DOMException)?.name === "AbortError") return;
        setError(true);
        setLoading(false);
      }
    }, SEARCH_DEBOUNCE_MS);

    return () => {
      window.clearTimeout(timer);
      controller.abort();
    };
  }, [query, category, page, open, browsing, retryKey]);

  useEffect(() => {
    setPage(0);
  }, [query, category]);

  const handleAdd = useCallback(
    (object: CatalogueObject) => {
      if (isAdded(object)) return;
      onAdd(object);
      inputRef.current?.focus();
    },
    [isAdded, onAdd]
  );

  const onKeyDown = (event: KeyboardEvent<HTMLInputElement>) => {
    if (event.key === "ArrowDown") {
      event.preventDefault();
      setOpen(true);
      setActiveIndex((index) => Math.min(results.length - 1, index + 1));
    } else if (event.key === "ArrowUp") {
      event.preventDefault();
      setActiveIndex((index) => Math.max(0, index - 1));
    } else if (event.key === "Home") {
      event.preventDefault();
      setActiveIndex(0);
    } else if (event.key === "End") {
      event.preventDefault();
      setActiveIndex(results.length - 1);
    } else if (event.key === "Enter") {
      if (open && activeIndex >= 0 && results[activeIndex]) {
        event.preventDefault();
        handleAdd(results[activeIndex]);
      }
    } else if (event.key === "Escape") {
      if (open) {
        event.preventDefault();
        setOpen(false);
      } else if (query) {
        setQuery("");
      }
    } else if (event.key === "Tab") {
      setOpen(false);
    }
  };

  const clear = () => {
    setQuery("");
    setResults([]);
    setActiveIndex(-1);
    inputRef.current?.focus();
  };

  return (
    <div className="obs-combobox">
      <div className="obs-combobox__field">
        <SearchIcon className="obs-combobox__search" size={17} />
        <input
          ref={inputRef}
          id="target-search"
          type="text"
          className="obs-input obs-combobox__input"
          placeholder={S.targets.searchPlaceholder}
          aria-label={S.targets.searchLabel}
          role="combobox"
          aria-expanded={open}
          aria-controls={listboxId}
          aria-autocomplete="list"
          aria-activedescendant={
            activeIndex >= 0 ? `${listboxId}-option-${activeIndex}` : undefined
          }
          value={query}
          onChange={(event) => {
            setQuery(event.target.value);
            setOpen(true);
            setPage(0);
          }}
          onFocus={() => setOpen(true)}
          onKeyDown={onKeyDown}
          autoComplete="off"
        />
        {query ? (
          <button
            type="button"
            className="obs-combobox__clear"
            aria-label={S.targets.clear}
            onClick={clear}
          >
            <CloseIcon size={15} />
          </button>
        ) : null}
      </div>

      <div
        className="obs-chiprow"
        role="radiogroup"
        aria-label={S.targets.browseLabel}
        id={categoryId}
      >
        {CATEGORY_ORDER.map((value) => (
          <button
            key={value}
            type="button"
            role="radio"
            aria-checked={category === value}
            className={`obs-chip${category === value ? " is-selected" : ""}`}
            onClick={() => {
              onCategoryChange(value);
              setOpen(true);
            }}
          >
            {S.targets.categories[value as keyof typeof S.targets.categories]}
          </button>
        ))}
      </div>

      {open ? (
        <div
          className="obs-popover"
          ref={popoverRef}
          id={listboxId}
          role="listbox"
          aria-label={S.targets.sectionLabel}
          onMouseDown={(event) => event.preventDefault()}
        >
          {!query ? (
            <p className="obs-popover__label">{S.targets.popular}</p>
          ) : null}

          {loading && results.length === 0 ? (
            <div className="obs-skeleton-list" aria-live="polite">
              <span className="visually-hidden">{S.targets.loading}</span>
              {Array.from({ length: 4 }, (_, index) => (
                <div className="obs-skeleton-row" key={index}>
                  <span className="obs-skeleton obs-skeleton--thumb" />
                  <span className="obs-skeleton obs-skeleton--line" />
                </div>
              ))}
            </div>
          ) : error ? (
            <div className="obs-popover__state" role="alert">
              <p>{S.targets.error}</p>
              <button
                type="button"
                className="obs-btn obs-btn--ghost obs-btn--sm"
                onClick={() => setRetryKey((key) => key + 1)}
              >
                {S.targets.retry}
              </button>
            </div>
          ) : results.length === 0 ? (
            <p className="obs-popover__state">
              {fill(S.targets.empty, { query: query.trim() })}
            </p>
          ) : (
            <>
              {results.map((object, index) => {
                const added = isAdded(object);
                return (
                  <div
                    key={object.id}
                    id={`${listboxId}-option-${index}`}
                    role="option"
                    aria-selected={index === activeIndex}
                    aria-disabled={added}
                    className={`obs-suggestion${
                      index === activeIndex ? " is-active" : ""
                    }${added ? " is-added" : ""}`}
                    tabIndex={-1}
                    onMouseEnter={() => setActiveIndex(index)}
                    onClick={() => handleAdd(object)}
                    onKeyDown={(event) => {
                      if (event.key === "Enter" || event.key === " ") {
                        event.preventDefault();
                        handleAdd(object);
                      }
                    }}
                  >
                    <span className="obs-suggestion__thumb" aria-hidden="true">
                      <CategoryIcon category={object.category} size={20} />
                    </span>
                    <span className="obs-suggestion__body">
                      <span className="obs-suggestion__name">
                        <Highlight text={object.name} query={query} />
                        {object.catalogueId ? (
                          <span className="obs-mono obs-suggestion__id">
                            {object.catalogueId}
                          </span>
                        ) : null}
                      </span>
                      <span className="obs-suggestion__meta">
                        <span className="obs-pill">
                          {CATEGORY_LABELS[object.category]}
                        </span>
                        <span className="obs-suggestion__desc">
                          {object.description}
                        </span>
                      </span>
                    </span>
                    <span
                      className={`obs-suggestion__action${
                        added ? " is-added" : ""
                      }`}
                    >
                      {added ? (
                        <>
                          <CheckIcon size={15} />
                          {S.targets.added}
                        </>
                      ) : (
                        S.targets.add
                      )}
                    </span>
                  </div>
                );
              })}
              {hasMore ? (
                <button
                  type="button"
                  className="obs-popover__more"
                  onClick={() => setPage((value) => value + 1)}
                >
                  {S.targets.showMore}
                </button>
              ) : null}
              {!loading && total > 0 ? (
                <p className="obs-popover__count" aria-hidden="true">
                  {total} {total === 1 ? "object" : "objects"}
                </p>
              ) : null}
            </>
          )}
        </div>
      ) : null}
    </div>
  );
}

