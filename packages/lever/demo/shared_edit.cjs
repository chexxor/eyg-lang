// lever M2 shared-scope editing demonstration (plan lever.md, L2.2).
//
// Drives the running lever app in headless Chromium through one edit gesture
// on small/13_shared_list - a pure program whose let-bound list is used by
// two record fields (the L2.3 finding: that is where the naive edit is
// ambiguous). The gesture: click the element leaf `1` in the FIRST list,
// replace it with 9. The phenomenon demonstrated: provenance pins the edit
// to the shared traced node, so ONE edit changes BOTH lists - the "apply to
// all occurrences" shape M3's chooser would mediate, here resolved by the
// trace without a chooser. Prints an evidence table and exits non-zero if
// any step of the discipline (preview before apply, both lists changed, one
// undo) did not hold.
//
// Run (from packages/lever, with the app built and served):
//   gleam build --target javascript
//   python3 -m http.server 8124 &
//   NODE_PATH="$(npm root -g)" node demo/shared_edit.cjs http://127.0.0.1:8124/index.html
//
// This is a demo harness, not a package dependency: it uses the host's
// globally installed playwright, so `gleam.toml` gains nothing.

const url = process.argv[2] || "http://127.0.0.1:8124/index.html";
const program = "13_shared_list";
const replacement = "9";
const original = "1";

const countOf = (text, needle) => text.split(needle).length - 1;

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

  // Select the shared-list program and wait for its editable canvas.
  await page.click('.programs button:text-is("' + program + '")');
  await page.waitForFunction(
    (prog) => {
      const current = document.querySelector(".programs button.current");
      const canvas = document.querySelector(".canvas");
      if (!current || !canvas) return false;
      if (current.textContent.trim() !== prog) return false;
      return canvas.querySelectorAll("button.leaf").length === 6;
    },
    program,
    { timeout: 15000 },
  );
  const initial = await page.$eval(".canvas", (el) => el.textContent.trim());
  const leafCount = await page.$$eval(".canvas button.leaf", (els) => els.length);
  log("selected", program + " leaves=" + leafCount + " canvas=" + JSON.stringify(initial));

  // The shared shape: every element appears in BOTH lists before the edit.
  const bothBefore =
    countOf(initial, original) === 2 &&
    countOf(initial, "2") === 2 &&
    countOf(initial, "3") === 2;
  log("shared-shape", "each element rendered twice before the edit: " + bothBefore);

  // Click the first element leaf (`1`, in the FIRST list): editor prefilled.
  await page.click(".canvas button.leaf");
  await page.waitForSelector(".edit-panel input", { timeout: 5000 });
  const prefill = await page.$eval(".edit-panel input", (el) => el.value);
  log("clicked-leaf", "editor prefilled=" + JSON.stringify(prefill));

  // Type the replacement and submit: the edit is synthesized and previewed.
  await page.fill(".edit-panel input", replacement);
  await page.click('.edit-panel button[type="submit"]');
  await page.waitForSelector(".preview", { timeout: 5000 });
  const preview = await page.$eval(".preview", (el) => {
    const dts = [...el.querySelectorAll("dt")].map((d) => d.textContent.trim());
    const dds = [...el.querySelectorAll("dd")].map((d) => d.textContent.trim());
    return dts.map((dt, i) => dt + "=" + (dds[i] || "")).join("  ");
  });
  log("preview", preview);

  // Apply: the patch lands; the shared node means BOTH lists change.
  await page.click('.preview button:text-is("apply")');
  await page.waitForTimeout(300);
  const afterApply = await page.$eval(".canvas", (el) => el.textContent.trim());
  const bothAfter = countOf(afterApply, replacement) === 2;
  log("applied", "canvas=" + JSON.stringify(afterApply));
  log("both-lists-changed", "one edit changed both lists: " + bothAfter);
  const undoVisible = (await page.$(".undo")) !== null;
  log("undo-visible", String(undoVisible));

  // Undo: the shared tree is restored in both lists at once.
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

  // The discipline held iff: the program rendered six leaves with every
  // element in both lists, the preview named both values, apply changed BOTH
  // lists to the replacement, an undo affordance appeared, and undo restored
  // the shared original in both lists.
  const ok =
    leafCount === 6 &&
    bothBefore &&
    prefill === original &&
    preview.includes(original) &&
    preview.includes(replacement) &&
    bothAfter &&
    undoVisible &&
    countOf(afterUndo, original) === 2 &&
    countOf(afterUndo, replacement) === 0 &&
    errors.length === 0;
  console.log(ok ? "\nSHARED EDIT DISCIPLINE: PASS" : "\nSHARED EDIT DISCIPLINE: FAIL");
  process.exit(ok ? 0 : 1);
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});