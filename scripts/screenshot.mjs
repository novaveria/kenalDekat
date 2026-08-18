/**
 * Dev helper: capture mobile + desktop screenshots of a running local server.
 * Usage: node scripts/screenshot.mjs <url> <out-dir> [name]
 */
import { chromium } from "playwright";

const url = process.argv[2] ?? "http://localhost:3000";
const outDir = process.argv[3] ?? ".";
const name = process.argv[4] ?? "shot";

const VIEWPORTS = {
  mobile: { width: 390, height: 844 },
  desktop: { width: 1440, height: 900 },
};

const browser = await chromium.launch({
  executablePath: process.env.CHROMIUM_PATH ?? "/opt/pw-browsers/chromium",
});

for (const [label, viewport] of Object.entries(VIEWPORTS)) {
  const page = await browser.newPage({ viewport, deviceScaleFactor: 2 });
  await page.goto(url, { waitUntil: "networkidle" });
  await page.screenshot({ path: `${outDir}/${name}-${label}.png`, fullPage: true });
  await page.close();
}

await browser.close();
