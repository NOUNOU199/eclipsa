import { chromium } from "playwright";
import { mkdir, writeFile } from "node:fs/promises";
import path from "node:path";

const BASE_URL = process.env.QA_URL ?? "http://localhost:5176";
const OUT_ROOT = path.resolve("qa/observation");
const VIEWPORTS = [
  { name: "1440x900", width: 1440, height: 900 },
  { name: "1920x1080", width: 1920, height: 1080 },
  { name: "1280x720", width: 1280, height: 720 },
  { name: "820x1180", width: 820, height: 1180 },
  { name: "390x844", width: 390, height: 844 },
];

const browser = await chromium.launch({
  headless: true,
  executablePath: process.env.QA_CHROME ?? "/usr/bin/chromium",
  args: ["--no-sandbox", "--enable-unsafe-swiftshader"],
});

const results = [];
const consoleMessages = [];

function isIgnorable(text) {
  return (
    text.includes("GL Driver Message") ||
    text.includes("GPU stall due to ReadPixels") ||
    text.includes("Failed to load resource") ||
    text.includes("net::ERR_FAILED")
  );
}

async function newPage(context) {
  const page = await context.newPage();
  page.on("console", (message) => {
    const text = message.text();
    if (isIgnorable(text)) return;
    if (message.type() === "error" || message.type() === "warning") {
      consoleMessages.push({ type: message.type(), text });
    }
  });
  page.on("pageerror", (error) => {
    consoleMessages.push({ type: "pageerror", text: error.message });
  });
  await page.addInitScript(() => {
    try {
      if (!window.sessionStorage.getItem("qa-cleared")) {
        window.localStorage.clear();
        window.sessionStorage.setItem("qa-cleared", "1");
      }
    } catch {
      /* ignore */
    }
  });
  return page;
}

async function screenshot(page, viewport, name, fullPage = false) {
  const dir = path.join(OUT_ROOT, viewport.name);
  await mkdir(dir, { recursive: true });
  await page.screenshot({ path: path.join(dir, `${name}.png`), fullPage });
}

async function choosePlace(page, inputId, resultsId, query) {
  await page.locator(`#${inputId}`).scrollIntoViewIfNeeded();
  await page.fill(`#${inputId}`, query);
  await page.waitForTimeout(650);
  const option = page.locator(`#${resultsId} button`).first();
  await option.waitFor({ state: "visible", timeout: 4000 });
  await option.click();
  await page.waitForTimeout(450);
}

async function addArea(page, query) {
  await page.getByRole("button", { name: /Add another area/ }).click();
  await choosePlace(page, "area-search", "area-search-results", query);
  await page.waitForTimeout(500);
}

async function fillRequest(page) {
  // Target via keyboard.
  const search = page.locator("#target-search");
  await search.fill("m42");
  await page.waitForTimeout(600);
  await search.press("ArrowDown");
  await search.press("Enter");
  await page.waitForTimeout(300);

  // Starting location.
  await choosePlace(page, "start-search", "start-search-results", "Algiers");

  // Two preferred areas with different radii.
  await addArea(page, "Chrea");
  await addArea(page, "Tipaza");
  const rows = page.locator(".obs-area");
  await rows.nth(0).locator(".obs-area__select").click();
  await page.locator(".obs-area.is-selected .obs-radius__input").fill("20");
  await page.locator(".obs-area.is-selected .obs-radius__input").blur();
  await rows.nth(1).locator(".obs-area__select").click();
  await page.locator(".obs-area.is-selected .obs-radius__input").fill("50");
  await page.locator(".obs-area.is-selected .obs-radius__input").blur();

  // Search modes preserve area data.
  await page
    .getByRole("radio", { name: /Search anywhere within my travel limit/ })
    .click();
  await page
    .getByRole("radio", { name: /Search around my preferred areas/ })
    .click();
  await page.getByRole("radio", { name: /Fixed observation point/ }).click();
  await page
    .getByRole("radio", { name: /Search around my preferred areas/ })
    .click();

  // Dates and time constraints (crossing midnight).
  await page.locator("#dates").scrollIntoViewIfNeeded();
  const days = page.locator(
    ".obs-calendar__day:not(.is-outside):not(:disabled)"
  );
  await days.nth(0).click();
  await days.nth(4).click();
  await page.fill("#departure-time", "19:00");
  await page.fill("#return-time", "02:00");

  // Maximum travel time.
  await page.locator("#max-travel").scrollIntoViewIfNeeded();
  await page.locator(".obs-travel__input").fill("120");
  await page.locator(".obs-travel__input").blur();

  // Transport.
  await page.locator("#transport").scrollIntoViewIfNeeded();
  await page
    .locator(".obs-segmented")
    .filter({ hasText: "Walking" })
    .getByText("Car", { exact: true })
    .click();
  await page
    .locator(".obs-segmented")
    .filter({ hasText: "Not needed" })
    .getByText("Preferred", { exact: true })
    .click();

  // Equipment.
  await page.locator("#equipment").scrollIntoViewIfNeeded();
  await page
    .locator(".obs-equipment-type")
    .filter({ hasText: "Naked eye" })
    .click();

  // Notes.
  await page.locator("#notes-input").scrollIntoViewIfNeeded();
  await page.fill(
    "#notes-input",
    "I prefer sites with easy access and I am observing with a group."
  );
  await page.waitForTimeout(900);
}

async function runViewport(viewport) {
  const context = await browser.newContext({
    viewport: { width: viewport.width, height: viewport.height },
    deviceScaleFactor: 1,
  });
  const page = await newPage(context);
  const record = { viewport: viewport.name, checks: {} };

  await page.goto(`${BASE_URL}/plan/new`, {
    waitUntil: "domcontentloaded",
    timeout: 30000,
  });
  await page.waitForSelector(".obs-heading__title", { timeout: 15000 });
  await page.waitForTimeout(2200);

  record.checks.noHorizontalScroll = await page.evaluate(
    () => document.documentElement.scrollWidth <= window.innerWidth + 1
  );
  await screenshot(page, viewport, "empty");
  await screenshot(page, viewport, "empty-full", true);

  // Night-vision mode.
  await page.locator(".obs-night-toggle").click();
  await page.waitForTimeout(300);
  await screenshot(page, viewport, "night-vision");
  await page.locator(".obs-night-toggle").click();

  // Fill the request.
  await fillRequest(page);

  // Reload mid-way: the draft URL and all values must be restored.
  record.checks.draftUrl = /\/plan\/[^/]+\/edit/.test(page.url());
  await page.reload({ waitUntil: "domcontentloaded", timeout: 30000 });
  await page.waitForSelector(".obs-heading__title", { timeout: 15000 });
  await page.waitForTimeout(1800);
  record.checks.resumeWorks =
    (await page.locator(".obs-area").count()) === 2 &&
    (await page.locator(".obs-target").count()) === 1;
  record.checks.targets = await page.locator(".obs-target").count();
  record.checks.areas = await page.locator(".obs-area").count();
  record.checks.areaMarkers = await page.locator(".obs-map-marker--area").count();
  record.checks.startMarker = await page.locator(".obs-map-marker--start").count();
  record.checks.noHorizontalScrollFilled = await page.evaluate(
    () => document.documentElement.scrollWidth <= window.innerWidth + 1
  );

  await page.locator(".obs-heading").scrollIntoViewIfNeeded();
  await page.waitForTimeout(500);
  await screenshot(page, viewport, "filled");
  await screenshot(page, viewport, "filled-full", true);

  // Validation error state.
  await page.locator("#return-time").scrollIntoViewIfNeeded();
  await page.fill("#return-time", "");
  await page.locator(".obs-actionbar__compare").click();
  await page.waitForTimeout(900);
  record.checks.focusIssues = await page.evaluate(() =>
    Boolean(document.activeElement?.closest(".obs-issues"))
  );
  await screenshot(page, viewport, "validation-errors");

  // Fix and open confirmation dialog.
  await page.locator("#return-time").scrollIntoViewIfNeeded();
  await page.fill("#return-time", "02:00");
  await page.waitForTimeout(300);
  await page.locator(".obs-actionbar__compare").click();
  await page.waitForTimeout(500);
  record.checks.dialog = await page.locator(".obs-dialog").count();
  await screenshot(page, viewport, "confirm-dialog");

  // Freeze and compare.
  if (record.checks.dialog) {
    await page.locator(".obs-dialog .obs-btn--light").click();
    await page.waitForTimeout(1400);
    record.checks.compareUrl = page.url().includes("/compare");
    record.checks.frozen = await page.evaluate(() => {
      try {
        const store = JSON.parse(
          window.localStorage.getItem("astrogaze.observation.drafts.v1") ??
            "{}"
        );
        const values = Object.values(store);
        const frozen = values.find((item) => item.status === "frozen");
        return Boolean(frozen && frozen.gearSnapshot && frozen.frozenAt);
      } catch {
        return false;
      }
    });
  }

  record.consoleMessages = consoleMessages.slice(-8);
  results.push(record);
  await context.close();
}

async function runMapInteractions() {
  const context = await browser.newContext({
    viewport: { width: 1440, height: 900 },
  });
  const page = await newPage(context);
  const record = { viewport: "map-interactions", checks: {} };
  await page.goto(`${BASE_URL}/plan/new`, {
    waitUntil: "domcontentloaded",
    timeout: 30000,
  });
  await page.waitForSelector("#obs-map-canvas canvas", { timeout: 20000 });
  await page
    .locator(".obs-map__overlay")
    .waitFor({ state: "hidden", timeout: 20000 })
    .catch(() => undefined);
  await page.waitForTimeout(1500);

  // Click to place the start.
  const map = page.locator(".obs-map");
  await map.scrollIntoViewIfNeeded();
  await page.waitForTimeout(500);
  const box = await map.boundingBox();
  if (box) {
    await page.mouse.click(
      box.x + box.width * 0.55,
      box.y + box.height * 0.55
    );
    await page.waitForTimeout(1800);
  }
  record.checks.startPlaced = await page.locator("#start-location").count();

  // Add two areas by clicking the map.
  await page.getByRole("radio", { name: "Add area" }).click();
  if (box) {
    await page.mouse.click(
      box.x + box.width * 0.32,
      box.y + box.height * 0.55
    );
    await page.waitForTimeout(1500);
    await page.mouse.click(
      box.x + box.width * 0.68,
      box.y + box.height * 0.55
    );
    await page.waitForTimeout(1500);
    if ((await page.locator(".obs-area").count()) < 2) {
      await page.mouse.click(
        box.x + box.width * 0.5,
        box.y + box.height * 0.72
      );
      await page.waitForTimeout(1500);
    }
  }
  record.checks.areaCount = await page.locator(".obs-area").count();
  record.checks.areaMarkers = await page.locator(
    ".obs-map-marker--area"
  ).count();

  // Radius handle drag updates the numeric input live.
  const handle = page.locator(".obs-map-handle");
  record.checks.radiusHandle = await handle.count();
  if (await handle.count()) {
    const before = await page
      .locator(".obs-area.is-selected .obs-radius__input")
      .inputValue();
    const handleBox = await handle.boundingBox();
    if (handleBox) {
      await page.mouse.move(
        handleBox.x + handleBox.width / 2,
        handleBox.y + handleBox.height / 2
      );
      await page.mouse.down();
      await page.mouse.move(
        handleBox.x + handleBox.width / 2 + 40,
        handleBox.y + handleBox.height / 2,
        { steps: 6 }
      );
      await page.mouse.up();
      await page.waitForTimeout(600);
    }
    const after = await page
      .locator(".obs-area.is-selected .obs-radius__input")
      .inputValue();
    record.checks.radiusDragChanged = before !== after;
  }

  // Select from the list updates the map selection.
  const rows = page.locator(".obs-area");
  if (await rows.count()) {
    await rows.nth(0).locator(".obs-area__select").click();
    await page.waitForTimeout(300);
    record.checks.listSelect = await page.locator(".obs-area.is-selected").count();
  }

  // Fit all and Escape returns to Pan.
  await page.getByRole("button", { name: "Fit all" }).click();
  await page.waitForTimeout(600);
  await page.locator(".obs-map").focus();
  await page.keyboard.press("Escape");
  record.checks.panMode = await page
    .getByRole("radio", { name: "Pan" })
    .getAttribute("aria-checked");

  // Fixed-site hides circles but keeps area data.
  await page
    .getByRole("radio", { name: /Fixed observation point/ })
    .click();
  await page.waitForTimeout(400);
  record.checks.areasKeptInFixed = await page.locator(".obs-area").count();

  // Circles are geodesic; verified by unit test too. Capture the map.
  await screenshot(page, { name: "1440x900" }, "map");

  // Blocked tiles: the form must still work.
  const blockedContext = await browser.newContext({
    viewport: { width: 1280, height: 800 },
  });
  await blockedContext.route("**/*.mvt*", (route) => route.abort());
  await blockedContext.route("**/tiles.basemaps.cartocdn.com/**", (route) =>
    route.abort()
  );
  await blockedContext.route("**/nominatim.openstreetmap.org/**", (route) =>
    route.abort()
  );
  const blocked = await blockedContext.newPage();
  await blocked.addInitScript(() => {
    try {
      window.localStorage.clear();
    } catch {
      /* ignore */
    }
  });
  await blocked.goto(`${BASE_URL}/plan/new`, {
    waitUntil: "domcontentloaded",
    timeout: 30000,
  });
  await blocked.waitForSelector("#start-search", { timeout: 15000 });
  await choosePlace(blocked, "start-search", "start-search-results", "Algiers");
  await addArea(blocked, "Chrea");
  record.checks.blockedFormWorks =
    (await blocked.locator("#start-location").count()) > 0 &&
    (await blocked.locator(".obs-area").count()) === 1;
  await screenshot(blocked, { name: "1280x720" }, "map-blocked");
  await blockedContext.close();

  record.consoleMessages = consoleMessages.slice(-8);
  results.push(record);
  await context.close();
}

for (const viewport of VIEWPORTS) {
  try {
    await runViewport(viewport);
  } catch (error) {
    results.push({
      viewport: viewport.name,
      error: String(error),
    });
  }
}

try {
  await runMapInteractions();
} catch (error) {
  results.push({ viewport: "map-interactions", error: String(error) });
}

await mkdir(OUT_ROOT, { recursive: true });
await writeFile(
  path.join(OUT_ROOT, "results.json"),
  JSON.stringify({ results, consoleMessages }, null, 2)
);

console.log(JSON.stringify({ results, consoleMessages }, null, 2));
await browser.close();
