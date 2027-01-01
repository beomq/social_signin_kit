import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import { once } from "node:events";
import { mkdtempSync, readFileSync, rmSync } from "node:fs";
import { createServer } from "node:http";
import { tmpdir } from "node:os";
import { basename, join } from "node:path";
import { text } from "node:stream/consumers";
import test from "node:test";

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
const styles = readFileSync(new URL("../styles.css", import.meta.url));
const logo = readFileSync(new URL("../brand/logo-light.svg", import.meta.url));

async function stopChrome(browser, exited) {
  if (!browser.pid || browser.exitCode !== null || browser.signalCode !== null) return;
  // Only our detached group, including any renderer holding a pipe open.
  try {
    if (process.platform === "win32") browser.kill("SIGKILL");
    else process.kill(-browser.pid, "SIGKILL");
  } catch (error) {
    // The browser can exit between the status check and the signal.
    if (error.code !== "ESRCH") throw error;
  }
  await exited;
}

// A DOM dump also waits for Chrome to exit. Instead, let the page report
// its own result, with a fresh listener and browser profile for each launch.
async function checkInChrome(t, fontSize, html) {
  const dir = mkdtempSync(join(tmpdir(), "header-links-"));
  // A late report from another launch cannot match even if a port is reused.
  const pagePath = `/${basename(dir)}`;
  const server = createServer();
  let pageRequested = false;
  const report = new Promise((resolve, reject) => {
    server.on("request", (req, res) => {
      if (req.method === "GET" && req.url === pagePath) {
        pageRequested = true;
        res.writeHead(200, { "Content-Type": "text/html; charset=utf-8" }).end(html);
      } else if (req.url === "/styles.css") {
        res.writeHead(200, { "Content-Type": "text/css" }).end(styles);
      } else if (req.url === "/brand/logo-light.svg") {
        res.writeHead(200, { "Content-Type": "image/svg+xml" }).end(logo);
      } else if (pageRequested && req.method === "POST" && req.url === pagePath) {
        text(req).then(resolve, reject);
        res.writeHead(204).end();
      } else {
        res.writeHead(404).end();
      }
    });
  });

  try {
    await once(server.listen(0, "127.0.0.1"), "listening");
    const browser = spawn(chrome, [
      "--headless", "--no-first-run", "--disable-background-networking",
      `--user-data-dir=${dir}`, `--blink-settings=defaultFontSize=${fontSize}`,
      `http://127.0.0.1:${server.address().port}${pagePath}`,
    ], { detached: process.platform !== "win32", stdio: ["ignore", "ignore", "pipe"] });
    let stderr = "";
    browser.stderr.setEncoding("utf8").on("data", (chunk) => {
      stderr = (stderr + chunk).slice(-8192);
    });
    const exited = once(browser, "exit");
    let passed = false;
    try {
      const result = await Promise.race([
        report,
        exited,
        once(AbortSignal.timeout(15000), "abort").then(() => null),
      ]);
      const stage = pageRequested ? "waiting for the header checks" : "before loading the page";
      if (Array.isArray(result)) {
        const [code, signal] = result;
        assert.fail(`Chrome exited ${stage}: ${signal ?? code}`);
      }
      if (result === null) {
        t.diagnostic(`Chrome timed out ${stage} after 15s`);
        return false;
      }
      assert.deepEqual(JSON.parse(result), []);
      passed = true;
      return true;
    } finally {
      await stopChrome(browser, exited);
      browser.stderr.destroy();
      if (!passed && stderr) t.diagnostic(`Chrome stderr:\n${stderr}`);
    }
  } finally {
    server.close();
    server.closeAllConnections();
    rmSync(dir, { recursive: true, force: true });
  }
}

// Media queries in rem use the browser's default font, not a CSS override on html.
for (const percent of [200, 300]) {
  test(`each header link receives a press at its center at ${percent}% text`, async (t) => {
    const fontSize = (16 * percent) / 100;
    const html = `<!doctype html><body><script>
      const report = (failures) => fetch(location.pathname, {
        method: "POST", body: JSON.stringify(failures),
      });
      window.onerror = (message) => report([["page error", message]]);
      for (const width of [320, 390]) {
        for (const [page, header] of ${JSON.stringify(headers)}) {
          const frame = document.createElement("iframe");
          frame.title = page;
          frame.width = width;
          frame.height = 1100;
          frame.srcdoc = '<!doctype html><link rel="stylesheet" href="styles.css">' + header;
          document.body.append(frame);
        }
      }
      window.onload = () => {
        const failures = [];
        const frames = document.querySelectorAll("iframe");
        if (frames.length !== ${2 * headers.length}) failures.push(["missing frames", frames.length]);
        for (const frame of frames) {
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
        report(failures);
      };
    </script>`;
    // Only silence warrants one restart, within the original 30s budget.
    if (await checkInChrome(t, fontSize, html)) return;
    t.diagnostic("Restarting Chrome once with a fresh profile");
    assert.ok(await checkInChrome(t, fontSize, html), "No header result from either Chrome launch");
  });
}
