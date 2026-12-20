import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";
import { runInNewContext } from "node:vm";

const read = (path) => readFileSync(new URL(`../${path}`, import.meta.url), "utf8");
const runtime = read("i18n.js");
const files = { chooser: "index", getting: "getting-started", providers: "providers" };
const asset = (path) => JSON.parse(read(path));
const response = (path) => ({ ok: true, json: () => asset(path) });

// Supply the page's actual bindings, but no layout/measurement APIs.
function start(page, query, respond = response, signals = AbortSignal) {
  const file = `${files[page]}.html`;
  const html = read(file);
  const location = new URL(`https://example.test/kit/${file}${query}`);
  const calls = [];
  const events = [];
  const listeners = {};
  const element = (attrs = {}) => ({
    dataset: {},
    getAttribute: (name) => attrs[name],
    setAttribute(name, value) { this[name] = value; },
    addEventListener(name, handler) { this[name] = handler; },
    append(...children) { this.children = children; },
    focus() { document.activeElement = this; },
    remove() { document.alert = null; },
    hasAttribute: (name) => name in attrs,
  });
  const nodes = Array.from(html.matchAll(/<[^>]*\bdata-i18n[^>]*>/g), ([tag]) =>
    element(Object.fromEntries(Array.from(tag.matchAll(/(data-i18n[\w-]*)="([^"]+)"/g),
      ([, attr, key]) => [attr, key]))));
  const byKey = (key, attr = "data-i18n") => nodes.find((node) => node.getAttribute(attr) === key);
  const toggle = byKey("language.toggle");
  toggle.closest = () => toggle;
  const link = element({ href: "providers.html?from=test#google" });
  const meta = element();
  const target = { open: true, scrollIntoView() { this.scrolled = true; } };
  const document = {
    baseURI: location.href,
    documentElement: {},
    body: {
      dataset: { page: html.match(/data-page="([^"]+)"/)[1] },
      prepend(node) { document.alert = node; },
    },
    querySelector: (selector) => selector === "[data-language-toggle]" ? toggle : meta,
    querySelectorAll: (selector) => selector === "a[href]" ? [toggle, link] :
      nodes.filter((node) => node.hasAttribute(selector.slice(1, -1))),
    getElementById: (id) => id === "google" ? target : null,
    createElement: () => element(),
    addEventListener(name, handler) { listeners[name] = handler; },
  };
  const window = {
    location,
    history: { replaceState(_state, _title, url) { location.href = url.href; } },
    addEventListener(name, handler) { listeners[name] = handler; },
    dispatchEvent(event) { events.push([event.type, event.detail.locale]); },
  };
  runInNewContext(runtime, {
    document, window, URL, URLSearchParams, AbortSignal: signals,
    CustomEvent: class {
      constructor(type, { detail }) { this.type = type; this.detail = detail; }
    },
    fetch(path, options) { calls.push(path); return respond(path, options); },
  });
  return { api: window.siteI18n, calls, events, document, meta, location, link, toggle, target, byKey, listeners };
}

for (const page of Object.keys(files)) {
  test(`${page}: direct navigation fetches only the requested page and language`, async () => {
    const en = asset(`locales/${page}.en.json`);
    const ko = asset(`locales/${page}.ko.json`);
    assert.deepEqual(Object.keys(en).sort(), Object.keys(ko).sort());
    for (const [lang, table] of Object.entries({ en, ko })) {
      const site = start(page, lang === "en" ? "" : "?lang=ko");
      await site.api.ready;
      assert.deepEqual(site.calls, [`locales/${page}.${lang}.json`]);
      assert.equal(site.document.title, table[`meta.${page}.title`]);
      assert.equal(site.meta.content, table[`meta.${page}.description`]);
      assert.equal(site.document.documentElement.lang, lang);
      assert.equal(site.toggle["aria-label"], table["language.toggleAria"]);
      assert.equal(site.link.href, `/kit/providers.html?from=test&lang=${lang}#google`);
      if (page !== "providers") assert.equal(table["providers.body.google"], undefined);
      if (page !== "chooser") assert.equal(table["chooser.dynamic.loading"], undefined);
      if (page === "getting") {
        const key = "getting.events.copyName";
        assert.equal(site.byKey(key, "data-i18n-copy-name").dataset.copyName, table[key]);
        for (const [, success] of read("getting-started.html").matchAll(/data-copy-success-key="([^"]+)"/g)) {
          assert.equal(typeof table[success], "string");
        }
      }
    }
  });
}

test("provider HTML, evidence and deep links survive a cached round trip", async () => {
  const site = start("providers", "?ref=docs&lang=ko#google");
  await site.api.ready;
  assert.equal(site.target.scrolled, true);
  assert.equal(site.byKey("providers.title").textContent, "제공자 안내");
  assert.equal(site.toggle.href, "/kit/providers.html?ref=docs&lang=en#google");
  for (const lang of ["ko", "en", "ko"]) {
    if (site.api.locale !== lang) assert.equal(await site.api.setLocale(lang), true);
    const table = asset(`locales/providers.${lang}.json`);
    const bodies = site.document.querySelectorAll("[data-i18n-html]");
    assert.equal(bodies.length, 35);
    for (const body of bodies) {
      assert.equal(body.innerHTML, table[body.getAttribute("data-i18n-html")]);
      assert.match(body.innerHTML, /provider-practical/);
    }
    const key = "provider.evidence.signInButton";
    assert.equal(site.byKey(key).textContent, table[key]);
    assert.equal(site.location.search, `?ref=docs&lang=${lang}`);
    assert.equal(site.location.hash, "#google");
  }
  assert.deepEqual(site.calls, ["locales/providers.ko.json", "locales/providers.en.json"]);
});

test("toggle updates chooser messages without replacing the user's search input", async () => {
  const site = start("chooser", "?lang=invalid");
  await site.api.ready;
  const search = site.byKey("chooser.search", "data-i18n-placeholder");
  search.value = "apple";
  site.listeners.click({ target: site.toggle, preventDefault() {} });
  await new Promise((resolve) => setImmediate(resolve));
  assert.equal(search.value, "apple");
  assert.equal(search.placeholder, site.api.t("chooser.search"));
  assert.match(site.api.chooserMessages.reorderButton("Apple", 2, 3), /Apple.*3.*2/);
  assert.deepEqual(site.events.at(-1), ["languagechange", "ko"]);
  assert.equal(site.location.search, "?lang=ko");
});

test("initial failure leaves readiness pending until a focused retry succeeds", async () => {
  let fail = true;
  const site = start("getting", "?lang=ko", (path) => fail ? { ok: false, status: 503 } : response(path));
  let ready = false;
  site.api.ready.then(() => { ready = true; });
  await new Promise((resolve) => setImmediate(resolve));
  assert.equal(ready, false);
  assert.equal(site.document.alert.role, "alert");
  assert.equal(site.document.alert.lang, "ko");
  const retry = site.document.alert.children[1];
  assert.equal(site.document.activeElement, retry);
  fail = false;
  await retry.click();
  await site.api.ready;
  assert.equal(site.document.alert, null);
  assert.equal(site.document.documentElement.lang, "ko");
  assert.equal(site.calls.length, 2);
});

test("a malformed switch cannot partially replace the current page", async () => {
  const site = start("providers", "#google", (path) =>
    path.endsWith(".ko.json") ? { ok: true, json: () => ({}) } : response(path));
  await site.api.ready;
  assert.equal(await site.api.setLocale("ko"), false);
  assert.equal(site.byKey("providers.title").textContent, "Provider guide");
  assert.equal(site.api.locale, "en");
  assert.equal(site.location.search, "");
  assert.equal(site.document.alert.role, "alert");
});

test("a stalled body times out and retry applies messages before catalog startup", async () => {
  const deadline = new AbortController();
  const signals = {
    timeout(ms) {
      assert.ok(ms > 0 && ms <= 15000);
      return deadline.signal.aborted ? AbortSignal.timeout(ms) : deadline.signal;
    },
  };
  const site = start("chooser", "?lang=ko", (path, { signal }) => {
    if (signal !== deadline.signal) return response(path);
    return {
      ok: true,
      json: () => new Promise((_, reject) => {
        signal.addEventListener("abort", () => reject(signal.reason));
      }),
    };
  }, signals);
  let startup;
  site.api.ready.then(() => {
    startup = [site.document.documentElement.lang, site.api.chooserMessages.loading,
      site.byKey("chooser.title").textContent];
  });
  await new Promise((resolve) => setImmediate(resolve));
  deadline.abort();
  await new Promise((resolve) => setImmediate(resolve));
  assert.equal(startup, undefined);
  await site.document.activeElement.click();
  const table = asset("locales/chooser.ko.json");
  assert.deepEqual(startup, ["ko", table["chooser.dynamic.loading"], table["chooser.title"]]);
});

test("concurrent switches share a request and late responses cannot override the latest choice", async () => {
  let finish;
  const pending = new Promise((resolve) => { finish = resolve; });
  const site = start("chooser", "", (path) => path.endsWith(".ko.json") ? pending : response(path));
  await site.api.ready;
  const first = site.api.setLocale("ko");
  const second = site.api.setLocale("ko");
  await site.api.setLocale("en");
  finish(response("locales/chooser.ko.json"));
  assert.equal(await first, false);
  assert.equal(await second, false);
  assert.equal(site.calls.length, 2);
  assert.equal(site.api.locale, "en");
  assert.equal(site.document.documentElement.lang, "en");
});
