// lever M1 editing demonstration harness (plan lever.md, L1.6).
//
// Drives the running lever app in headless Chromium through one full edit
// gesture on a pure corpus program: select it, click an editable leaf, type a
// replacement, confirm the preview, apply, then undo. Prints an evidence table
// and exits non-zero if any step of the discipline (preview before apply, one
// undo) did not hold.
//
// Run (from packages/lever, with the app built and served):
//   gleam build --target javascript
//   python3 -m http.server 8124 &
//   NODE_PATH="$(npm root -g)" node demo/edit.cjs http://127.0.0.1:8124/index.html 04_record
//
// This is a demo harness, not a package dependency: it uses the host's
// globally installed playwright, so `gleam.toml` gains nothing.

const url = process.argv[2] || "http://127.0.0.1:8124/index.html";
const program = process.argv[3] || "04_record";
const replacement = process.argv[4] || "Bob";
const original = process.argv[5] || "Alice";

async function main() {
  const { chromium } = require("playwright");
  const browser = await chromium.launch();
  const page = await browser.newPage();

  const errors = [];
  page.on("pageerror", (e) => errors.push("pageerror: " + String(e)));
  page.on("console", (m) => {
    if (m.type() === "error") errors.push("console: " + m.text());
  });

  const evidence = [];
  const log = (step, detail) => {
    evidence.push([step, detail]);
    console.log("[" + step + "] " + detail);
  };

  await page.goto(url);
  await page.waitForSelector(".programs button", { timeout: 15000 });
  await page.waitForTimeout(500);

  // Select the program and wait for an editable leaf to appear. Waiting on
  // the selected button being `current` too avoids reading the canvas of the
  // program that was selected before this one.
  await page.click('.programs button:text-is("' + program + '")');
  await page.waitForFunction(
    (prog) => {
      const current = document.querySelector(".programs button.current");
      const canvas = document.querySelector(".canvas");
      if (!current || !canvas) return false;
      if (current.textContent.trim() !== prog) return false;
      return canvas.querySelector("button.leaf") !== null;
    },
    program,
    { timeout: 15000 },
  );
  const initial = await page.$eval(".canvas", (el) => el.textContent.trim());
  log("selected", program + " canvas=" + JSON.stringify(initial));

  // Click the first editable leaf: the editor opens, prefilled.
  await page.click(".canvas button.leaf");
  await page.waitForSelector(".edit-panel input", { timeout: 5000 });
  const prefill = await page.$eval(".edit-panel input", (el) => el.value);
  log("clicked-leaf", "editor prefilled=" + JSON.stringify(prefill));

  // Type a replacement and submit: the edit is synthesized and previewed.
  await page.fill(".edit-panel input", replacement);
  await page.click('.edit-panel button[type="submit"]');
  await page.waitForSelector(".preview", { timeout: 5000 });
  const preview = await page.$eval(".preview", (el) => {
    const dts = [...el.querySelectorAll("dt")].map((d) => d.textContent.trim());
    const dds = [...el.querySelectorAll("dd")].map((d) => d.textContent.trim());
    return dts.map((dt, i) => dt + "=" + (dds[i] || "")).join("  ");
  });
  log("preview", preview);

  // Apply: the patch lands, the canvas updates, one undo entry exists.
  await page.click('.preview button:text-is("apply")');
  await page.waitForTimeout(300);
  const afterApply = await page.$eval(".canvas", (el) => el.textContent.trim());
  log("applied", "canvas=" + JSON.stringify(afterApply));
  const undoVisible = (await page.$(".undo")) !== null;
  log("undo-visible", String(undoVisible));

  // Undo: the previous tree is restored.
  let afterUndo = "(no undo button)";
  if (undoVisible) {
    await page.click(".undo");
    await page.waitForTimeout(300);
    afterUndo = await page.$eval(".canvas", (el) => el.textContent.trim());
  }
  log("undone", "canvas=" + JSON.stringify(afterUndo));

  console.log(
    "\nconsole errors: " + (errors.length ? errors.join(" | ") : "none"),
  );

  await browser.close();

  // The discipline held iff: the program started on the original value, the
  // preview named both values, apply changed the canvas to the replacement,
  // an undo affordance appeared, and undo restored the original.
  const ok =
    initial.includes(original) &&
    preview.includes(original) &&
    preview.includes(replacement) &&
    afterApply.includes(replacement) &&
    undoVisible &&
    afterUndo.includes(original) &&
    errors.length === 0;
  console.log(ok ? "\nEDIT DISCIPLINE: PASS" : "\nEDIT DISCIPLINE: FAIL");
  process.exit(ok ? 0 : 1);
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});