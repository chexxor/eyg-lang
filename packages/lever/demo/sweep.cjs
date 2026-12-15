// lever M0 corpus demonstration harness (plan lever.md, L0.5).
//
// Drives the running lever app in headless Chromium: selects every corpus
// program, records whether it parsed, evaluated, and what widget the value
// rendered as. Prints a TSV evidence table.
//
// Run (from packages/lever, with the app served and playwright available):
//   python3 -m http.server 8123 &
//   NODE_PATH="$(npm root -g)" node demo/sweep.cjs http://127.0.0.1:8123/index.html
//
// This is a demo harness, not a package dependency: it uses the host's
// globally installed playwright, so `gleam.toml` gains nothing.

const url = process.argv[2] || "http://127.0.0.1:8123/index.html";

async function main() {
  const { chromium } = require("playwright");
  const browser = await chromium.launch();
  const page = await browser.newPage();

  const consoleErrors = [];
  page.on("pageerror", (e) => consoleErrors.push("pageerror: " + String(e)));
  page.on("console", (m) => {
    if (m.type() === "error") consoleErrors.push("console: " + m.text());
  });

  await page.goto(url);
  await page.waitForSelector(".programs button", { timeout: 15000 });
  await page.waitForTimeout(800);

  const ids = await page.$$eval(".programs button", (bs) =>
    bs.map((b) => b.textContent.trim()),
  );

  const rows = [];
  for (const id of ids) {
    await page.click(`.programs button:text-is("${id}")`);
    // Wait for the canvas to settle on a result or a failure message.
    await page
      .waitForFunction(
        () => {
          const canvas = document.querySelector(".canvas");
          if (!canvas) return false;
          const t = canvas.textContent.trim();
          return (
            t !== "" &&
            !t.endsWith("loading...") &&
            !t.includes("loading...")
          );
        },
        { timeout: 15000 },
      )
      .catch(() => {});
    await page.waitForTimeout(120);

    const { widget, text } = await page.$eval(".canvas", (el) => {
      const first = el.firstElementChild;
      let widget = "empty";
      if (first) {
        widget = first.className
          ? first.tagName.toLowerCase() + "." + first.className.split(" ")[0]
          : first.tagName.toLowerCase();
      }
      return { widget, text: el.textContent.trim() };
    });

    let status = "ok";
    if (text.startsWith("parse:")) status = "parse-failed";
    else if (text.startsWith("evaluate:")) status = "eval-failed";
    else if (text === "loading..." || text === "") status = "no-result";

    rows.push([id, status, widget, text.slice(0, 60).replace(/\t/g, " ")]);
  }

  console.log("id\tstatus\twidget\tresult");
  for (const r of rows) console.log(r.join("\t"));

  const ok = rows.filter((r) => r[1] === "ok").length;
  console.error(
    `\n${ok}/${rows.length} programs rendered; console errors: ${
      consoleErrors.length ? consoleErrors.join(" | ") : "none"
    }`,
  );

  await browser.close();
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});