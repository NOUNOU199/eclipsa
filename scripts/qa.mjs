import { chromium } from "playwright";
import { mkdir, writeFile } from "node:fs/promises";
import path from "node:path";

const BASE_URL = process.env.QA_URL ?? "http://127.0.0.1:5180/";
const VIEWPORTS = [
  { name: "1280x720", width: 1280, height: 720 },
  { name: "1440x900", width: 1440, height: 900 },
  { name: "1920x1080", width: 1920, height: 1080 },
  { name: "390x844", width: 390, height: 844 },
];
const PROGRESS = [0, 0.15, 0.3, 0.45, 0.6, 0.75, 0.9, 1.0];
const MIN_DIAMETER = 0.4;
const MAX_DIAMETER = 0.92;
const OUT_ROOT = path.resolve("qa");

const browser = await chromium.launch({
  headless: true,
  executablePath: process.env.QA_CHROME ?? "/usr/bin/chromium",
  args: ["--no-sandbox", "--enable-unsafe-swiftshader"],
});
const results = [];
const consoleMessages = [];

for (const viewport of VIEWPORTS) {
  const context = await browser.newContext({
    viewport: { width: viewport.width, height: viewport.height },
    deviceScaleFactor: 1,
  });
  const page = await context.newPage();
  page.on("console", (message) => {
    const text = message.text();
    if (
      text.includes("GL Driver Message") ||
      text.includes("GPU stall due to ReadPixels")
    ) {
      return;
    }
    if (message.type() === "error" || message.type() === "warning") {
      consoleMessages.push({
        viewport: viewport.name,
        type: message.type(),
        text,
      });
    }
  });
  page.on("pageerror", (error) => {
    consoleMessages.push({
      viewport: viewport.name,
      type: "pageerror",
      text: error.message,
    });
  });

  const outDir = path.join(OUT_ROOT, viewport.name);
  await mkdir(outDir, { recursive: true });
  await page.goto(`${BASE_URL}?qa=1`, { waitUntil: "networkidle" });
  await page.waitForSelector(".loading.is-hidden", { timeout: 10000 }).catch(() => {});
  await page.waitForTimeout(900);

  for (const progress of PROGRESS) {
    await page.evaluate((value) => {
      const max = document.documentElement.scrollHeight - window.innerHeight;
      window.scrollTo(0, Math.round(max * value));
    }, progress);
    await page.waitForTimeout(1450);

    const box = await page.locator("[data-qa-planet]").boundingBox();
    const viewportMetrics = await page.evaluate(() => ({
      width: window.innerWidth,
      height: window.innerHeight,
      noHorizontalScroll:
        document.documentElement.scrollWidth <= window.innerWidth,
    }));
    const diameterVmin = box
      ? box.width / Math.min(viewportMetrics.width, viewportMetrics.height)
      : 0;
    const square = box ? Math.abs(box.width - box.height) <= 1 : false;
    const diameterOk =
      diameterVmin >= MIN_DIAMETER && diameterVmin <= MAX_DIAMETER;

    results.push({
      viewport: viewport.name,
      progress,
      width: box ? Number(box.width.toFixed(2)) : null,
      height: box ? Number(box.height.toFixed(2)) : null,
      delta: box ? Number(Math.abs(box.width - box.height).toFixed(3)) : null,
      diameterVmin: Number(diameterVmin.toFixed(4)),
      square,
      diameterOk,
      noHorizontalScroll: viewportMetrics.noHorizontalScroll,
    });

    await page.screenshot({
      path: path.join(outDir, `${progress.toFixed(2)}.png`),
      fullPage: false,
    });
  }

  const rocketChecks = [];
  for (const progress of [0.45, 0.9]) {
    await page.evaluate((value) => {
      const max = document.documentElement.scrollHeight - window.innerHeight;
      window.scrollTo(0, Math.round(max * value));
    }, progress);
    await page.waitForTimeout(1000);
    const before = await page
      .locator("[data-rocket]")
      .evaluateAll((nodes) =>
        nodes.map((node) => {
          const rect = node.getBoundingClientRect();
          return [rect.x, rect.y];
        })
      );
    await page.waitForTimeout(2000);
    const after = await page
      .locator("[data-rocket]")
      .evaluateAll((nodes) =>
        nodes.map((node) => {
          const rect = node.getBoundingClientRect();
          return [rect.x, rect.y];
        })
      );
    const moved = before.some((point, index) => {
      const next = after[index];
      return next && (Math.abs(point[0] - next[0]) > 1 || Math.abs(point[1] - next[1]) > 1);
    });
    rocketChecks.push({ progress, moved, before, after });
  }

  results.push({
    viewport: viewport.name,
    rocketChecks,
  });

  await context.close();
}

await browser.close();

const screenshotCount = PROGRESS.length * VIEWPORTS.length;
const geometryRows = results.filter((row) => row.progress !== undefined);
const failures = geometryRows.filter(
  (row) =>
    !row.square || !row.diameterOk || !row.noHorizontalScroll
);
const rocketFailures = results
  .filter((row) => row.rocketChecks)
  .flatMap((row) =>
    row.rocketChecks
      .filter((check) => !check.moved)
      .map((check) => ({ viewport: row.viewport, progress: check.progress }))
  );

const summary = {
  baseUrl: BASE_URL,
  screenshots: screenshotCount,
  geometryRows: geometryRows.length,
  failures,
  rocketFailures,
  consoleMessages,
};
await writeFile(
  path.join(OUT_ROOT, "results.json"),
  JSON.stringify({ summary, results }, null, 2)
);

console.log(`Screenshots: ${screenshotCount} -> ${OUT_ROOT}`);
console.log(
  "viewport  progress  w       h       |w-h|  diam(vmin)  square  diameter  noHScroll"
);
for (const row of geometryRows) {
  console.log(
    `${row.viewport.padEnd(9)} ${String(row.progress).padEnd(8)} ${String(
      row.width
    ).padEnd(7)} ${String(row.height).padEnd(7)} ${String(row.delta).padEnd(
      5
    )} ${String(row.diameterVmin).padEnd(11)} ${String(row.square).padEnd(
      7
    )} ${String(row.diameterOk).padEnd(9)} ${row.noHorizontalScroll}`
  );
}
console.log(`Geometry failures: ${failures.length}`);
console.log(`Rocket failures: ${rocketFailures.length}`);
console.log(`Console messages: ${consoleMessages.length}`);
for (const message of consoleMessages.slice(0, 12)) {
  console.log(`[${message.viewport}] ${message.type}: ${message.text}`);
}
if (failures.length || rocketFailures.length || consoleMessages.length) {
  process.exitCode = 1;
}
