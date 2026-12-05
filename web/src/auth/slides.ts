export type AuthSlide = {
  src: string;
  srcSet: string;
  avifSrcSet: string;
  lqip: string;
  alt: "";
  position: string;
  caption: string;
  credit: string;
  pan: [string, string];
};

const sizes = "(min-width: 900px) 580px, 100vw";

export const authSlides: AuthSlide[] = [
  {
    src: "/auth/sky-01-1400.webp",
    srcSet: "/auth/sky-01-700.webp 467w, /auth/sky-01-1400.webp 933w",
    avifSrcSet: "/auth/sky-01-700.avif 467w, /auth/sky-01-1400.avif 933w",
    lqip: "/auth/sky-01-lqip.webp",
    alt: "",
    position: "42% 58%",
    caption: "A quiet sky above the hills",
    credit: "",
    pan: ["1.4%", "-0.9%"],
  },
  {
    src: "/auth/sky-02-1400.webp",
    srcSet: "/auth/sky-02-700.webp 467w, /auth/sky-02-1400.webp 933w",
    avifSrcSet: "/auth/sky-02-700.avif 467w, /auth/sky-02-1400.avif 933w",
    lqip: "/auth/sky-02-lqip.webp",
    alt: "",
    position: "50% 55%",
    caption: "The Milky Way over a mountain valley",
    credit: "",
    pan: ["-1.1%", "0.8%"],
  },
  {
    src: "/auth/sky-03-1400.webp",
    srcSet: "/auth/sky-03-700.webp 469w, /auth/sky-03-1400.webp 937w",
    avifSrcSet: "/auth/sky-03-700.avif 469w, /auth/sky-03-1400.avif 937w",
    lqip: "/auth/sky-03-lqip.webp",
    alt: "",
    position: "62% 48%",
    caption: "The warm core of the Milky Way",
    credit: "",
    pan: ["1.2%", "0.9%"],
  },
];

export const imageSizes = sizes;
