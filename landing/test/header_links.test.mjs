import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import test from "node:test";
import { pathToFileURL } from "node:url";

const chrome = process.env.CHROME_EXECUTABLE ?? (process.platform === "darwin"
  ? "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
  : "google-chrome");
const pages = ["index.html", "getting-started.html", "providers.html"];
const headers = pages.map((page) => {
  const html = readFileSync(new URL(`../${page}`, import.meta.url), "utf8");
  const header = html.match(/<header\b[^>]*\bsite-header\b[^>]*>[\s\S]*?<\/header>/);
  assert.ok(header, `Missing site header in ${page}`);
  return [page, header[0]];
});

// Media queries in rem use the browser's default font, not a CSS override on html.
for (const percent of [200, 300]) {
  test(`each header link receives a press at its center at ${percent}% text`, (t) => {
    const dir = mkdtempSync(join(tmpdir(), "header-links-"));
    t.after(() => rmSync(dir, { recursive: true, force: true }));
    const file = join(dir, "headers.html");
    const fontSize = (16 * percent) / 100;
    writeFileSync(file, `<!doctype html><body><script>
      for (const width of [320, 390]) {
        for (const [page, header] of ${JSON.stringify(headers)}) {
          const frame = document.createElement("iframe");
          frame.title = page;
          frame.width = width;
          frame.height = 1100;
          frame.srcdoc = '<!doctype html><base href="${new URL("../", import.meta.url)}">' +
            '<link rel="stylesheet" href="styles.css">' + header;
          document.body.append(frame);
        }
      }
      window.onload = () => {
        const failures = [];
        for (const frame of document.querySelectorAll("iframe")) {
          const doc = frame.contentDocument;
          const win = frame.contentWindow;
          const links = doc.querySelectorAll(".site-header a");
          if (!doc.styleSheets.length || !doc.querySelector("a.language-link") ||
              links.length < 2 || win.innerWidth !== Number(frame.width) ||
              win.getComputedStyle(doc.documentElement).fontSize !== "${fontSize}px") {
            failures.push([frame.title, frame.width, "header or browser settings missing"]);
          }
          for (const link of links) {
            const { x, y, width, height } = link.getBoundingClientRect();
            const hit = doc.elementFromPoint(x + width / 2, y + height / 2)?.closest("a");
            if (hit !== link) {
              failures.push([frame.title, frame.width, link.textContent.trim(), hit?.textContent.trim()]);
            }
          }
        }
        document.body.textContent = JSON.stringify(failures);
      };
    </script>`);
    const output = execFileSync(chrome, [
      "--headless", "--no-first-run", "--disable-background-networking",
      `--user-data-dir=${dir}`, `--blink-settings=defaultFontSize=${fontSize}`,
      "--dump-dom", pathToFileURL(file).href,
    ], { encoding: "utf8", timeout: 30000 });
    assert.match(output, /<body>\[\]<\/body>/);
  });
}
