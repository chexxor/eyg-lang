// lever M1 freshness-gate / degradation harness (plan lever.md, L1.4/L1.5).
//
// Verifies that a program the shadow tracer cannot offer editable leaves for
// renders READ-ONLY: no `button.leaf` appears on the canvas. Two kinds of
// program reach that state:
//   - a builtin/effectful program (e.g. 01_arith): the tracer refuses it, so
//     `editable` is None and the canvas shows the real interpreter's value with
//     no editing affordance (the freshness gate, L1.5);
//   - a pure but computed program (e.g. 03_identity): the tracer traces it but
//     the value's origin is Computed (a lambda application), so the whole tree
//     is Frozen and renders with the reason editing is refused (L1.4).
//
// Run (from packages/lever, with the app served):
//   NODE_PATH="$(npm root -g)" node demo/readonly.cjs http://127.0.0.1:8124/index.html 01_arith
//
// Exits non-zero if an editable leaf unexpectedly appears, or on console errors.

const url = process.argv[2] || "http://127.0.0.1:8124/index.html";
const program = process.argv[3] || "01_arith";

async function main() {
  const { chromium } = require("playwright");
  const browser = await chromium.launch();
  const page = await browser.newPage();

  const errors = [];
  page.on("pageerror", (e) => errors.push("pageerror: " + String(e)));
  page.on("console", (m) => {
    if (m.type() === "error") errors.push("console: " + m.text());
  });

  await page.goto(url);
  await page.waitForSelector(".programs button", { timeout: 15000 });
  await page.waitForTimeout(500);

  await page.click('.programs button:text-is("' + program + '")');
  // Wait until the clicked program is the selected one AND its value has
  // loaded, so we never read the previously-selected program's canvas.
  await page.waitForFunction(
    (prog) => {
      const current = document.querySelector(".programs button.current");
      const canvas = document.querySelector(".canvas");
      if (!current || !canvas) return false;
      if (current.textContent.trim() !== prog) return false;
      const t = canvas.textContent.trim();
      return t !== "" && !t.includes("loading...");
    },
    program,
    { timeout: 15000 },
  );

  const { text, leaves, frozen } = await page.$eval(".canvas", (el) => ({
    text: el.textContent.trim(),
    leaves: el.querySelectorAll("button.leaf").length,
    frozen: el.querySelectorAll(".frozen").length,
  }));

  console.log(
    "[" +
      program +
      "] canvas=" +
      JSON.stringify(text) +
      " editable_leaves=" +
      leaves +
      " frozen_regions=" +
      frozen,
  );
  console.log("console errors: " + (errors.length ? errors.join(" | ") : "none"));

  await browser.close();

  // Read-only is expected: no editable leaves, and no console errors.
  const ok = leaves === 0 && errors.length === 0;
  console.log(ok ? "READ-ONLY: PASS" : "READ-ONLY: FAIL");
  process.exit(ok ? 0 : 1);
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});