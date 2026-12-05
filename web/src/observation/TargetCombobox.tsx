import {
  useCallback,
  useEffect,
  useId,
  useRef,
  useState,
  type KeyboardEvent,
  type ReactNode,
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
import { CategoryIcon, CloseIcon, SearchIcon } from "./Icons";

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
  pickedRows,
  readOnly,
}: {
  category: CategoryFilter;
  onCategoryChange: (category: CategoryFilter) => void;
  onAdd: (object: CatalogueObject) => void;
  isAdded: (object: CatalogueObject) => boolean;
  pickedRows: ReactNode;
  readOnly: boolean;
}) {
  const [query, setQuery] = useState("");
  const [results, setResults] = useState<CatalogueObject[]>([]);
  const [total, setTotal] = useState(0);
  const [page, setPage] = useState(0);
  const [hasMore, setHasMore] = useState(false);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState(false);
  const [retryKey, setRetryKey] = useState(0);
  const [activeIndex, setActiveIndex] = useState(-1);

  const inputRef = useRef<HTMLInputElement>(null);
  const abortRef = useRef<AbortController | null>(null);
  const listboxId = useId();
  const categoryId = useId();

  const browsing = query.trim().length === 0;
  const canSearch = browsing || query.trim().length >= MIN_QUERY_LENGTH;
  const available = canSearch ? results.filter((object) => !isAdded(object)) : [];

  useEffect(() => {
    if (!FEATURE_CATALOGUE_AUTOCOMPLETE) return;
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
  }, [query, category, page, browsing, retryKey]);

  useEffect(() => {
    setPage(0);
  }, [query, category]);

  const handleAdd = useCallback(
    (object: CatalogueObject) => {
      if (readOnly || isAdded(object)) return;
      setActiveIndex(-1);
      onAdd(object);
      inputRef.current?.focus();
    },
    [isAdded, onAdd, readOnly]
  );

  const onKeyDown = (event: KeyboardEvent<HTMLInputElement>) => {
    if (event.key === "ArrowDown") {
      event.preventDefault();
      setActiveIndex((index) => Math.min(available.length - 1, index + 1));
    } else if (event.key === "ArrowUp") {
      event.preventDefault();
      setActiveIndex((index) => Math.max(0, index - 1));
    } else if (event.key === "Home") {
      event.preventDefault();
      setActiveIndex(0);
    } else if (event.key === "End") {
      event.preventDefault();
      setActiveIndex(available.length - 1);
    } else if (event.key === "Enter") {
      if (activeIndex >= 0 && available[activeIndex]) {
        event.preventDefault();
        handleAdd(available[activeIndex]);
      }
    } else if (event.key === "Escape" && query) {
      setQuery("");
      setActiveIndex(-1);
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
          aria-expanded={true}
          aria-controls={listboxId}
          aria-autocomplete="list"
          aria-activedescendant={
            available[activeIndex] ? `${listboxId}-option-${activeIndex}` : undefined
          }
          value={query}
          onChange={(event) => {
            setQuery(event.target.value);
            setPage(0);
          }}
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
            }}
          >
            {S.targets.categories[value as keyof typeof S.targets.categories]}
          </button>
        ))}
      </div>

      {(category === "planet" || category === "moon") && <p className="obs-hint">Check the Moon and planets for your site and time in <a href="/darkness" target="_blank" rel="noreferrer">Sky conditions</a>.</p>}
      <div className="obs-popover obs-catalogue">
        {pickedRows}
        <div id={listboxId} role="listbox" aria-label={S.targets.sectionLabel}>
          {!query ? (
            <p className="obs-popover__label">{S.targets.popular}</p>
          ) : null}

          {!canSearch ? (
            <p className="obs-popover__state">Enter at least {MIN_QUERY_LENGTH} characters to search.</p>
          ) : loading && results.length === 0 ? (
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
              {available.map((object, index) => {
                return (
                  <div
                    key={object.id}
                    id={`${listboxId}-option-${index}`}
                    role="option"
                    aria-selected={index === activeIndex}
                    aria-disabled={readOnly}
                    className={`obs-suggestion${
                      index === activeIndex ? " is-active" : ""
                    }`}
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
                    <span className="obs-suggestion__action">
                      {S.targets.add}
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
      </div>
    </div>
  );
}
