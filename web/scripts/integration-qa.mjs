import assert from "node:assert/strict";
import { chromium } from "playwright";

// Run against a local account prepared by backend/examples/seed_model_demo.py.
const origin = new URL(process.env.WEB_ORIGIN || "http://127.0.0.1:5174");
assert(["127.0.0.1", "localhost"].includes(origin.hostname));
const { DEMO_EMAIL: email, DEMO_PASSWORD: password } = process.env;
assert(email && password, "Set the local demo observer credentials");
const browser = await chromium.launch();
try {
  const page = await browser.newPage({ reducedMotion: "reduce" });
  const errors = [];
  page.on("pageerror", error => errors.push(error.message));
  await page.goto(new URL("/dashboard", origin).href);
  await page.waitForURL("**/signin");
  await page.locator("input[type=email]").fill(email);
  await page.locator("input[type=password]").fill(password);
  await page.locator("button[type=submit]").click();
  await page.locator(".dash-grid").waitFor();

  // The seeded completed trip has a persisted model run and can start a new outing.
  await page.goto(new URL("/history", origin).href);
  await page.locator('main a[href^="/trip/"]').first().click();
  await page.getByRole("link", { name: "Open original comparison" }).click();
  await page.locator(".obs-site").first().waitFor();
  const selected = await page.locator(".obs-site__name").first().innerText();
  await page.reload();
  await page.getByRole("heading", { name: "Observing schedule" }).waitFor();
  assert.equal(await page.locator(".obs-site__name").first().innerText(), selected);
  await page.getByRole("button", { name: "Start now" }).click();
  await page.waitForURL("**/trip/*");
  await page.getByRole("button", { name: "Mark arrival" }).click();
  await page.getByRole("button", { name: "Ready to observe" }).click();
  await page.getByRole("region", {name:"Live session statistics"}).waitFor();
  await page.getByRole("button", { name: "pause", exact: true }).click();
  await page.getByRole("button", { name: "resume", exact: true }).click();
  await page.getByRole("button", { name: /^Mark .* observed$/ }).first().click();
  await page.getByRole("button", { name: /^Observed / }).first().waitFor();
  await page.getByRole("button", { name: "Finish trip" }).click();
  await page.getByRole("button", { name: "Load share preview" }).waitFor();
  await page.reload();
  await page.getByRole("button", { name: "Load share preview" }).click();
  await page.getByRole("button", { name: "Publish reviewed card" }).waitFor();

  await page.goto(new URL("/dashboard", origin).href);
  await page.locator(".dash-grid").waitFor();
  await page.getByRole("link", {name: "Inbox"}).click();
  await page.getByText("Session completed", {exact: true}).first().waitFor();

  await page.goto(new URL("/plan/new", origin).href);
  await page.locator("#target-search").fill("M31");
  await page.getByRole("option", {name: /andromeda/i}).first().click();
  await page.waitForURL("**/plan/*/edit");
  await page.reload();
  await page.getByText(/andromeda/i).first().waitFor();
  assert.deepEqual(errors, []);
  console.log("Passed local login, persisted comparison, trip actions, observations, private share preview, inbox, and draft reload.");
} finally {
  await browser.close();
}
