import {
  useCallback,
  useEffect,
  useRef,
  useState,
  type CSSProperties,
} from "react";
import { useDocumentVisibility } from "../hooks/useDocumentVisibility";
import { authStrings } from "./authStrings";
import { authSlides, imageSizes, type AuthSlide } from "./slides";

type AuthSlideshowProps = {
  index: number;
  onIndexChange: (index: number) => void;
  reducedMotion: boolean;
};

const TIMING = {
  hold: 6000,
  fade: 1400,
  reducedHold: 8000,
  reducedFade: 300,
};

function decodeImage(image: HTMLImageElement): Promise<void> {
  return new Promise((resolve) => {
    if (typeof image.decode === "function") {
      image.decode().then(resolve, resolve);
      return;
    }
    image.onload = () => resolve();
    image.onerror = () => resolve();
  });
}

function formatLabel(template: string, index: number, total: number): string {
  return template
    .replace("{index}", String(index))
    .replace("{total}", String(total));
}

function SlideImage({ slide, first }: { slide: AuthSlide; first: boolean }) {
  return (
    <picture
      className="auth-slide__picture"
      style={
        {
          transformOrigin: slide.position,
          "--pan-x": slide.pan[0],
          "--pan-y": slide.pan[1],
        } as CSSProperties
      }
    >
      <source
        type="image/avif"
        srcSet={slide.avifSrcSet}
        sizes={imageSizes}
      />
      <source type="image/webp" srcSet={slide.srcSet} sizes={imageSizes} />
      <img
        src={slide.src}
        srcSet={slide.srcSet}
        sizes={imageSizes}
        alt={slide.alt}
        aria-hidden="true"
        decoding="async"
        loading="eager"
        fetchPriority={first ? "high" : "auto"}
        draggable={false}
        className="auth-slide__img"
        style={{ objectPosition: slide.position }}
      />
    </picture>
  );
}

export default function AuthSlideshow({
  index,
  onIndexChange,
  reducedMotion,
}: AuthSlideshowProps) {
  const hidden = useDocumentVisibility();
  const [ready, setReady] = useState(false);
  const [leaving, setLeaving] = useState<number | null>(null);
  const [restartKey, setRestartKey] = useState(0);
  const fills = useRef<(HTMLSpanElement | null)[]>([]);
  const leavingTimer = useRef(0);
  const hold = reducedMotion ? TIMING.reducedHold : TIMING.hold;
  const fade = reducedMotion ? TIMING.reducedFade : TIMING.fade;

  useEffect(() => {
    let cancelled = false;
    const images = authSlides.map((slide) => {
      const image = new Image();
      image.decoding = "async";
      image.sizes = imageSizes;
      image.srcset = slide.srcSet;
      image.src = slide.src;
      return image;
    });

    const first = images[0];
    first
      ? decodeImage(first).then(() => {
          if (!cancelled) setReady(true);
        })
      : setReady(true);

    return () => {
      cancelled = true;
    };
  }, []);

  const requestIndex = useCallback(
    (nextIndex: number) => {
      window.clearTimeout(leavingTimer.current);
      setLeaving(index);
      onIndexChange(nextIndex);
      leavingTimer.current = window.setTimeout(() => {
        setLeaving(null);
      }, fade + 60);
    },
    [fade, index, onIndexChange]
  );

  useEffect(() => {
    return () => window.clearTimeout(leavingTimer.current);
  }, []);

  useEffect(() => {
    for (let item = 0; item < authSlides.length; item += 1) {
      const fill = fills.current[item];
      if (fill) fill.style.width = item < index ? "100%" : "0%";
    }

    if (!ready || hidden) return;

    let frame = 0;
    const started = performance.now();

    const tick = (now: number) => {
      const progress = Math.min(1, (now - started) / hold);
      const fill = fills.current[index];
      if (fill) fill.style.width = `${progress * 100}%`;

      if (progress >= 1) {
        requestIndex((index + 1) % authSlides.length);
        return;
      }
      frame = requestAnimationFrame(tick);
    };

    frame = requestAnimationFrame(tick);
    return () => cancelAnimationFrame(frame);
  }, [hidden, hold, index, ready, requestIndex, restartKey]);

  const handleIndicator = (nextIndex: number) => {
    if (nextIndex === index) {
      setRestartKey((value) => value + 1);
      return;
    }
    requestIndex(nextIndex);
  };

  return (
    <div
      className={`auth-slideshow${ready ? " is-ready" : ""}${
        reducedMotion ? " is-reduced" : ""
      }`}
      data-active-slide={index}
      style={{ "--auth-fade": `${fade}ms` } as CSSProperties}
    >
      <div
        className="auth-slideshow__placeholder"
        aria-hidden="true"
        style={{ backgroundImage: `url(${authSlides[0].lqip})` }}
      />

      <div className="auth-slides" aria-hidden="true">
        {authSlides.map((slide, slideIndex) => (
          <article
            className={`auth-slide${
              slideIndex === index ? " is-active" : ""
            }${slideIndex === leaving ? " is-leaving" : ""}`}
            data-slide-index={slideIndex}
            key={slide.src}
          >
            <SlideImage slide={slide} first={slideIndex === 0} />
            <div className="auth-slide__caption">
              <span>{slide.caption}</span>
              {slide.credit ? (
                <span className="auth-slide__credit">{slide.credit}</span>
              ) : null}
            </div>
          </article>
        ))}
      </div>

      <div className="auth-slide-overlay auth-slide-overlay--top" />
      <div className="auth-slide-overlay auth-slide-overlay--bottom" />
      <div className="auth-slide-overlay auth-slide-overlay--vignette" />
      <div className="auth-slide-overlay auth-slide-overlay--grain" />
      <div className="auth-slide-overlay auth-slide-overlay--seam" />

      <div className="auth-indicators" aria-label="Image slideshow">
        {authSlides.map((slide, slideIndex) => (
          <button
            type="button"
            className={`auth-indicator${
              slideIndex === index ? " is-active" : ""
            }`}
            key={slide.src}
            aria-label={formatLabel(
              authStrings.indicatorLabel,
              slideIndex + 1,
              authSlides.length
            )}
            aria-pressed={slideIndex === index}
            onClick={() => handleIndicator(slideIndex)}
          >
            <span
              className="auth-indicator__fill"
              ref={(node) => {
                fills.current[slideIndex] = node;
              }}
            />
          </button>
        ))}
      </div>
    </div>
  );
}
