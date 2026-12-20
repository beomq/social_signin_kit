import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";
import vm from "node:vm";

const source = readFileSync(new URL("../preview.js", import.meta.url), "utf8");
const origin = "https://example.test";

function host() {
  const events = {};
  const sent = [];
  const classes = new Set();
  let controls = [];
  let frame;
  let timer;
  let focused;
  const retry = {
    hidden: true,
    addEventListener(name, fn) { events[name] = fn; },
  };
  const surface = {
    getBoundingClientRect: () => ({ width: 340, height: 180, top: 20, bottom: 200 }),
    classList: {
      add: key => classes.add(key),
      remove: key => classes.delete(key),
      contains: key => classes.has(key),
    },
    contains: node => node === focused,
    prepend(node) { frame = node; },
    querySelectorAll() { return controls; },
  };
  const window = {
    innerHeight: 800,
    addEventListener(name, fn) { events[name] = fn; },
    requestIdleCallback(start) { events.start = start; },
  };
  vm.runInNewContext(source, {
    location: { origin },
    window,
    document: {
      get activeElement() { return focused; },
      querySelector(selector) { return selector === ".preview-surface" ? surface : retry; },
      createElement() {
        return {
          setAttribute() {}, addEventListener() {}, style: {},
          contentWindow: { postMessage(message, target) { sent.push({ message, target }); } },
          remove() { frame = null; },
        };
      },
    },
    IntersectionObserver: class {
      constructor(callback) { events.visibility = callback; }
      observe() {}
      disconnect() {}
    },
    setTimeout(fn) { timer = fn; },
    clearTimeout() { timer = null; },
  });
  return {
    events, retry, sent,
    get child() { return frame?.contentWindow; },
    get live() { return classes.has("is-flutter"); },
    get orderPending() { return classes.has("is-order-pending"); },
    get height() { return frame?.style.height; },
    timeout() { timer(); },
    select(...ids) { this.update(ids); },
    update(ids, options) {
      focused = options?.keyboardTarget ?? focused;
      controls = ids.map(id => ({ dataset: { previewId: id }, style: { setProperty() {} } }));
      window.updateButtonPreview({ locale: "en", items: ids.map(id => ({ id })) }, options);
    },
    receive(data, source = this.child, from = origin) {
      events.message({ source, origin: from, data });
    },
  };
}

test("only a visible preview can load, and only its latest same-origin layout replaces HTML", () => {
  const page = host();
  page.select("google");
  page.events.visibility([{ isIntersecting: false }]);
  assert.equal(page.events.start, undefined);
  page.events.visibility([{ isIntersecting: true }]);
  assert.equal(page.child, undefined);
  page.events.start();
  page.select("kakao");
  page.receive({ type: "preview:ready" }, {});
  page.receive({ type: "preview:ready" }, page.child, "https://unrelated.test");
  assert.equal(page.sent.length, 0);
  page.receive({ type: "preview:ready" });
  assert.equal(page.sent[0].target, origin);
  assert.equal(page.sent[0].message.items[0].id, "kakao");
  page.select("apple");
  const layout = { type: "preview:layout", bounds: [[0, 0, 240, 48]] };
  page.receive({ ...layout, revision: page.sent[0].message.revision });
  assert.equal(page.live, false);
  page.receive({ ...layout, revision: page.sent[1].message.revision });
  assert.equal(page.live, true);
  page.select();
  assert.equal(page.live, false);
});

test("adding providers keeps the last Flutter frame until the latest layout arrives", () => {
  const page = host();
  page.select("google");
  page.events.visibility([{ isIntersecting: true }]);
  page.events.start();
  page.receive({ type: "preview:ready" });
  const layout = (request, count) => page.receive({
    type: "preview:layout",
    revision: page.sent[request].message.revision,
    bounds: Array.from({ length: count }, (_, i) => [0, i * 60, 240, 48]),
  });
  layout(0, 1);
  const child = page.child;

  page.select("google", "apple");
  assert.equal(page.live, true);
  page.select("google", "apple", "naver");
  layout(1, 2);
  assert.equal(page.live, true);
  assert.equal(page.height, "48px");
  layout(2, 3);
  assert.equal(page.child, child);
  assert.equal(page.height, "168px");

  page.select("google", "naver");
  page.timeout();
  assert.equal(page.live, false);
  assert.equal(page.retry.hidden, false);
  page.events.click();
  page.receive({ type: "preview:ready" });
  assert.deepEqual(page.sent.at(-1).message.items.map(item => item.id), ["google", "naver"]);
});

test("only the matching keyboard layout reveals the moved button once", () => {
  const page = host();
  page.select("google", "apple");
  page.events.visibility([{ isIntersecting: true }]);
  page.events.start();
  page.receive({ type: "preview:ready" });
  const layout = revision => page.receive({
    type: "preview:layout", revision, bounds: [[0, 0, 240, 48], [0, 60, 240, 48]],
  });
  layout(1);
  let scrolls = 0;
  const keyboardTarget = { matches: () => true, scrollIntoView() { scrolls++; } };
  page.update(["apple", "google"], { reordered: true, keyboardTarget });
  layout(1);
  assert.equal(page.orderPending, true);
  assert.equal(scrolls, 0);
  layout(2);
  assert.equal(page.orderPending, false);
  assert.equal(scrolls, 1);
  layout(2);
  page.select("apple", "google");
  layout(3);
  assert.equal(scrolls, 1);
  page.update(["google", "apple"], { reordered: true });
  assert.equal(page.orderPending, true);
  page.timeout();
  assert.equal(page.orderPending, false);
});

test("leaving the viewport before idle cancels loading until visible again", () => {
  const page = host();
  page.select("apple");
  page.events.visibility([{ isIntersecting: true }]);
  const first = page.events.start;
  page.events.visibility([{ isIntersecting: true }, { isIntersecting: false }]);
  first();
  assert.equal(page.child, undefined);
  page.events.visibility([{ isIntersecting: true }]);
  page.events.start();
  assert.ok(page.child);
});

test("a stalled engine keeps HTML usable and retry sends the current selection", () => {
  const page = host();
  page.select("apple");
  page.events.visibility([{ isIntersecting: true }]);
  page.events.start();
  const old = page.child;
  page.timeout();
  assert.equal(page.retry.hidden, false);
  assert.equal(page.live, false);
  page.select("google", "naver");
  page.events.click();
  assert.notEqual(page.child, old);
  page.receive({ type: "preview:ready" }, old);
  assert.equal(page.sent.length, 0);
  page.receive({ type: "preview:ready" });
  assert.deepEqual(page.sent[0].message.items.map(item => item.id), ["google", "naver"]);
  page.receive({ type: "preview:error", revision: page.sent[0].message.revision });
  assert.equal(page.retry.hidden, false);
  assert.equal(page.live, false);
});
