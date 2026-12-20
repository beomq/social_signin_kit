import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import { readFileSync } from "node:fs";
import test from "node:test";
import { runInNewContext } from "node:vm";

const landing = new URL("../", import.meta.url);
const catalog = JSON.parse(readFileSync(new URL("logo-catalog.json", landing), "utf8"));
const chooser = readFileSync(new URL("chooser.js", landing), "utf8");
const integration = readFileSync(new URL("integration.js", landing), "utf8");
const pubspec = readFileSync(new URL("../pubspec.yaml", landing), "utf8");
const uiVersion = pubspec.match(/^version:\s+(\S+)$/m)[1];

// Run the browser script with its catalog supplied locally. UI events and
// network loading are outside these tests of the downloadable outputs.
const control = {
  dataset: {},
  addEventListener() {},
  querySelector: () => ({ textContent: "" }),
};
const messages = {
  shapeName: (shape) => shape,
  shapeRestricted: () => "",
  shapeUnverified: () => "",
  appearanceName: (appearance) => appearance,
  appearanceFallback: () => "",
  dragStarted: (name, position) => `Moving ${name} from ${position}`,
  dragDropped: (name, position) => `Dropped ${name} at ${position}`,
};
const context = {
  URL,
  window: { siteI18n: { locale: "en", chooserMessages: messages }, addEventListener() {} },
  document: {
    baseURI: "https://example.test/landing/",
    querySelector: () => control,
    querySelectorAll: () => [],
  },
  fetch: () => new Promise(() => {}),
};
const generate = runInNewContext(integration + "\n" + chooser + `
  (catalog, ids, appearance, shape, platform = "android", backend = "undecided", language = "en", source = "path") => {
    assertCatalog(catalog);
    state.byId = new Map(catalog.map(provider => [provider.id, provider]));
    state.selectedIds = ids;
    state.requestedAppearance = appearance;
    state.requestedShape = shape;
    locale = language;
    const manifest = buildManifest(buildDart());
    return { manifest, handoff: buildAgentHandoff(manifest), ...buildIntegrationPlan(platform, backend, source) };
  }
`, context);

test("a tap or a stationary release after a layout change preserves the intended order", () => {
  const classes = { add() {}, remove() {} };
  const button = {
    ...control,
    focus() {}, setPointerCapture() {}, hasPointerCapture: () => false,
    closest: selector => selector === ".preview-item" ? { classList: classes } : null,
  };
  let shifted = false;
  const preview = {
    ...control,
    classList: classes,
    querySelectorAll: () => [],
    querySelector(selector) {
      const left = selector.includes("google") ? 0 : 160;
      return { getBoundingClientRect: () => ({
        left, top: shifted ? 80 : 0, bottom: shifted ? 128 : 48, width: 150,
      }) };
    },
  };
  const tap = runInNewContext(chooser + `
    (catalog, button, offset, changeLayout) => {
      state.byId = new Map(catalog.map(p => [p.id, p]));
      state.selectedIds = ["google", "apple", "kakao"];
      state.direction = "horizontal";
      const input = {
        isPrimary: true, button: 0, pointerId: 1, clientX: 150, clientY: 80,
        preventDefault() {},
      };
      beginPreviewDrag(input, "kakao", button);
      const position = { ...input, clientX: input.clientX + offset };
      if (changeLayout) {
        trackPreviewPointer({ ...position, type: "pointermove" });
        changeLayout();
      }
      trackPreviewPointer({ ...position, type: "pointerup" });
      return { dart: buildDart(), dragging: isPreviewDragging() };
    }
  `, {
    ...context,
    CSS: { escape: id => id },
    document: { ...context.document, querySelector: () => preview },
  });
  for (const offset of [0, 2]) {
    const { dart, dragging } = tap(catalog, button, offset);
    assert.equal(dragging, false);
    assert.match(dart, /Social\.google[\s\S]*Social\.apple[\s\S]*Social\.kakao/);
  }
  const release = tap(catalog, button, 12, () => { shifted = true; });
  assert.equal(release.dragging, false);
  assert.match(release.dart, /Social\.google[\s\S]*Social\.apple[\s\S]*Social\.kakao/);
});

test("a pending control without a hit area is not a drop target", () => {
  const preview = {
    ...control,
    querySelector(selector) {
      const width = selector.includes("naver") ? 0 : 150;
      return { getBoundingClientRect: () => ({
        left: 0, top: 0, bottom: 48, width, height: 48,
      }) };
    },
  };
  const dropBelowApple = runInNewContext(chooser + `
    (direction, ids) => {
      state.selectedIds = ids;
      state.direction = direction;
      return visualInsertionIndex(80, 60, "google");
    }
  `, {
    ...context,
    CSS: { escape: id => id },
    document: { ...context.document, querySelector: () => preview },
  });
  for (const direction of ["vertical", "horizontal"]) {
    assert.equal(dropBelowApple(direction, ["google", "apple", "naver"]), 1);
    assert.equal(dropBelowApple(direction, ["google", "naver", "apple"]), 2);
  }
});

test("each archive export includes the hash of its selected PNG member", () => {
  const ids = catalog.map(provider => provider.id);
  for (const appearance of ["providerDefault", "light", "dark"]) {
    const { manifest, handoff } = generate(catalog, ids, appearance, "rounded");
    for (const { id, logo } of manifest.providers) {
      if (!logo.archive) continue;
      const bytes = readFileSync(new URL(logo.previewPath, landing));
      const hash = createHash("sha256").update(bytes).digest("hex");
      assert.equal(logo.archive.memberSha256, hash, `${id} / ${appearance}`);
      assert.ok(handoff.includes(`Archive member SHA-256: ${hash}`));
    }
  }
});

test("schema 2 preserves source-page routes and emits labelled wide logo ratios", () => {
  const ids = ["notion", "facebook", "instagram", "steam", "zoom"];
  for (const shape of ["rounded", "pill", "circle"]) {
    const { manifest } = generate(catalog, ids, "providerDefault", shape);
    assert.equal(manifest.schemaVersion, 2);
    for (const { id, logo, rendering } of manifest.providers) {
      if (id === "steam" || id === "zoom") {
        assert.equal(logo.downloadMethod, "direct");
        assert.equal(
          manifest.integration.dart.includes(`logoAspectRatio: ${rendering.logoAspectRatio},`),
          shape !== "circle",
        );
      } else {
        assert.equal(logo.downloadMethod, "source-page");
        assert.equal(logo.downloadUrl, null);
        assert.match(logo.sourcePage, /^https:\/\//);
      }
    }
  }
});

test("JSON and text handoffs connect an existing loading state to isLoading", () => {
  const { manifest, handoff } = generate(catalog, ["google"], "light", "rounded");
  assert.match(manifest.integration.instruction, /isLoading/);
  assert.match(handoff, /isLoading/);
});

test("Dart shares the list appearance and only overrides a provider fallback", () => {
  const { manifest } = generate(catalog, ["google", "facebook", "apple"], "light", "rounded");
  const dart = manifest.integration.dart;
  assert.equal(dart.match(/appearance: SocialButtonAppearance\.light,/g)?.length, 1);
  assert.match(dart, /Social\.facebook,[^)]*appearance: SocialButtonAppearance\.providerDefault,/);
  assert.deepEqual(Array.from(manifest.providers, p => p.effectiveAppearance),
    ["light", "providerDefault", "light"]);
});

test("every appearance has a WebP preview without replacing the original PNG handoff", () => {
  const ids = catalog.map(p => p.id);
  for (const mode of ["providerDefault", "light", "dark"]) {
    const { manifest } = generate(catalog, ids, mode, "rounded");
    for (const { logo, effectiveAppearanceStyle } of manifest.providers) {
      assert.match(logo.previewPath, /^\.\.\/assets\/.+\.png$/);
      const file = context.thumbnailPath(effectiveAppearanceStyle.previewAsset);
      const bytes = readFileSync(new URL(file, landing));
      assert.equal(bytes.toString("ascii", 8, 12), "WEBP", file);
    }
  }
});

function plan(ids, platform, backend, language) {
  return generate(catalog, ids, "light", "rounded", platform, backend, language);
}

test("a cached catalog without purposes still exports Dart, JSON v2 and the handoff", () => {
  const legacy = catalog.map(({ purpose, ...entry }) => entry);
  const ids = legacy.map(({ id }) => id);
  const expected = plan(ids, "android", "firebase");
  const actual = generate(legacy, ids, "light", "rounded", "android", "firebase");
  assert.deepEqual(actual.manifest, expected.manifest);
  assert.equal(actual.handoff, expected.handoff);
  assert.ok(actual.rows.every(row => row.modules.length === 0));
  assert.match(actual.markdown, /Setup unavailable/);
  assert.doesNotMatch(actual.markdown, /dependencies:|undefined/);

  const invalid = legacy.map(entry => ({ ...entry, asset: { ...entry.asset, source: null } }));
  assert.throws(() => generate(invalid, ids, "light", "rounded"), /Missing asset.source/);
});

test("a malformed purpose only suppresses setup for its own provider", () => {
  const ids = ["google", "kakao"];
  const expected = plan(ids, "android", "firebase", "ko");
  for (const purpose of [null, "unknown", "toString", "__proto__", ["authentication"]]) {
    const mixed = catalog.map(entry => entry.id === "google" ? { ...entry, purpose } : entry);
    const actual = generate(mixed, ids, "light", "rounded", "android", "firebase", "ko");
    assert.deepEqual(actual.manifest, expected.manifest);
    assert.equal(actual.handoff, expected.handoff);
    assert.equal(actual.rows[0].purpose, "연동 정보 없음");
    assert.equal(actual.rows[0].modules.length, 0);
    assert.deepEqual(actual.rows[1], expected.rows[1]);
    assert.doesNotMatch(actual.markdown, /social_signin_kit_google|undefined/);
  }
});

test("all platform, backend and locale combinations keep the same asset contract", () => {
  const ids = catalog.map(provider => provider.id);
  for (const locale of ["ko", "en"]) {
    const baseline = plan(ids, "android", "undecided", locale);
    for (const platform of ["android", "ios", "web"]) {
      for (const backend of ["undecided", "custom", "firebase", "supabase"]) {
        const { rows, manifest, markdown } = plan(ids, platform, backend, locale);
        assert.deepEqual(manifest, baseline.manifest);
        assert.equal(rows.length, ids.length);
        assert.doesNotMatch(markdown, /undefined|\[object Object\]/);
        for (const [index, row] of rows.entries()) {
          assert.equal(row.callback, manifest.providers[index].callbackPlaceholder);
          assert.equal(new URL(row.source).protocol, "https:");
          assert.ok(row.steps.length && row.purpose);
          if (["authorization", "unverified"].includes(catalog[index].purpose)) {
            assert.equal(row.modules.length, 0);
          }
          for (const module of row.modules) {
            const name = `social_signin_kit_${module}`;
            const pubspec = readFileSync(new URL(`../packages/${name}/pubspec.yaml`, landing), "utf8");
            assert.ok(pubspec.startsWith(`name: ${name}\n`));
          }
        }
      }
    }
  }
});

test("Markdown follows selection, removal and reorder without changing JSON v2", () => {
  for (const ids of [catalog.map(({ id }) => id), ["apple", "google"], ["google"], []]) {
    const { rows, markdown, manifest } = plan(ids, "ios", "firebase");
    assert.deepEqual(Array.from(rows, row => row.id), ids);
    assert.equal(manifest.schemaVersion, 2);
    assert.equal(markdown === "", ids.length === 0);
    let previous = -1;
    for (const provider of manifest.providers) {
      const index = markdown.indexOf(provider.callbackPlaceholder);
      assert.ok(index > previous, provider.id);
      assert.ok(manifest.integration.dart.includes(provider.callbackPlaceholder));
      assert.equal(provider.purpose, undefined);
      previous = index;
    }
    if (!ids.includes("apple")) assert.ok(!markdown.includes("handleApplePressed"));
  }
});

test("Firebase chooses a single flow per provider and names the server boundary", () => {
  const ids = ["google", "apple", "kakao", "naver"];
  const { rows, markdown } = plan(ids, "android", "firebase");
  assert.deepEqual(Array.from(rows, row => row.modules.join("+")), [
    "google+firebase", "firebase", "kakao+firebase", "naver+firebase",
  ]);
  assert.match(markdown, /signInWithGoogleIdToken/);
  assert.match(markdown, /signInWithApple\(\)/);
  assert.match(markdown, /SHA/);
  assert.match(markdown, /signInWithCustomToken/);
  assert.match(markdown, /server/i);
  assert.match(plan(["google"], "ios", "firebase").markdown, /REVERSED_CLIENT_ID/);
  const web = plan(ids, "web", "firebase");
  assert.match(web.markdown, /signInWithGooglePopup/);
  assert.doesNotMatch(web.markdown, /GoogleSignInAdapter|NaverSignInAdapter|KakaoSignInAdapter/);
});

test("a checkout example installs each selected SDK module once and omits unused ones", () => {
  const ids = ["google", "apple", "kakao", "naver", "notion"];
  for (const [backend, names] of [
    ["firebase", ["google", "firebase", "kakao", "naver"]],
    ["supabase", ["supabase"]],
    ["custom", ["google", "apple", "kakao", "naver"]],
    ["undecided", []],
  ]) {
    const { markdown } = plan(ids, "android", backend, "ko");
    const paths = Array.from(markdown.matchAll(/^    path: \.\.\/social_signin_kit\/packages\/social_signin_kit_(\w+)$/gm),
      match => match[1]);
    assert.deepEqual(paths, names);
    for (const name of names) {
      assert.ok(markdown.includes(`  social_signin_kit_${name}:\n    path: `));
    }
    assert.equal(markdown.includes("dependencies:"), names.length > 0);
  }
  assert.doesNotMatch(plan(["notion", "nintendo"], "ios", "custom").markdown, /dependencies:/);
});

test("copying or downloading the install block uses the same pinned SDKs in selection order", () => {
  const ids = ["google", "apple", "kakao", "naver", "notion"];
  const expected = ["google", "firebase", "kakao", "naver"];
  for (const language of ["en", "ko"]) {
    const git = generate(catalog, ids, "light", "rounded", "android", "firebase", language, "git");
    const path = generate(catalog, ids, "light", "rounded", "android", "firebase", language, "path");
    assert.deepEqual(git.manifest, path.manifest);
    assert.equal(git.handoff, path.handoff);
    assert.deepEqual(git.rows, path.rows);
    for (const result of [git, path]) {
      assert.ok(result.markdown.includes("```yaml\n" + result.yaml + "\n```"));
      assert.deepEqual(Array.from(result.yaml.matchAll(/^  social_signin_kit_(\w+):$/gm), m => m[1]), expected);
      const dependency = `social_signin_kit: ^${uiVersion}`;
      assert.ok(result.yaml.startsWith(`dependencies:\n  ${dependency}\n`));
      assert.equal(result.manifest.package.version, `^${uiVersion}`);
      assert.ok(result.manifest.package.dependencyInstruction.includes(dependency));
      assert.ok(result.handoff.includes(dependency));
    }
    const refs = Array.from(git.yaml.matchAll(/^      ref: ([0-9a-f]{40})$/gm), m => m[1]);
    assert.equal(refs.length, expected.length);
    assert.equal(new Set(refs).size, 1);
    assert.equal(git.yaml.match(/url: https:\/\/github\.com\/beomq\/social_signin_kit\.git/g).length, expected.length);
    assert.deepEqual(Array.from(git.yaml.matchAll(/^      path: packages\/social_signin_kit_(\w+)$/gm), m => m[1]), expected);
    assert.doesNotMatch(git.yaml, /\.\.\//);
    assert.doesNotMatch(path.yaml, /git:|ref:|url:/);
  }
});

test("no install snippet for an empty selection or a flow without an adapter", () => {
  for (const [ids, backend] of [[[], "firebase"], [["notion"], "custom"], [["naver"], "supabase"], [["google"], "undecided"]]) {
    const result = generate(catalog, ids, "light", "rounded", "ios", backend, "en", "git");
    assert.equal(result.yaml, "");
    assert.doesNotMatch(result.markdown, /dependencies:/);
  }
});

test("provider search accepts English, Korean and spaced names", () => {
  const find = query => catalog.filter(p => context.matchesProvider(p, query)).map(p => p.id);
  assert.deepEqual(find("  GoogLE  "), ["google"]);
  assert.deepEqual(find("구글"), ["google"]);
  assert.deepEqual(find("네이버"), ["naver"]);
  assert.deepEqual(find("kakao"), ["kakao"]);
  assert.deepEqual(find("Epic Games"), ["epicGames"]);
  assert.deepEqual(find("no providers match"), []);
  assert.equal(find("  ").length, 35);
});

test("search and selected-only filters leave hidden providers in every export", () => {
  const ids = ["apple", "google", "kakao"];
  const before = generate(catalog, ids, "light", "rounded", "ios", "firebase");
  const choices = catalog.map(p => ({ dataset: { providerId: p.id } }));
  const filter = runInNewContext(`
    (choices, query, checked) => {
      state.catalog = [...state.byId.values()];
      elements.providerGrid = { children: choices };
      elements.search = { value: query };
      elements.selectedOnly = { checked };
      elements.noMatches = { hidden: true };
      filterProviders();
      return { empty: !elements.noMatches.hidden, exports: buildManifest(buildDart()),
        plan: buildIntegrationPlan("ios", "firebase", "path") };
    }
  `, context);
  for (const [query, selectedOnly, visible] of [
    ["구글", true, ["google"]],
    ["네이버", true, []],
    ["", true, ["apple", "google", "kakao"]],
    ["", false, catalog.map(p => p.id)],
  ]) {
    const result = filter(choices, query, selectedOnly);
    const shown = choices.filter(label => !label.hidden).map(label => label.dataset.providerId);
    assert.deepEqual(shown.sort(), visible.sort());
    assert.equal(result.empty, visible.length === 0);
    assert.deepEqual(result.exports, before.manifest);
    assert.equal(result.plan.markdown, before.markdown);
  }
});

test("web Google, hosted OAuth and unsupported combinations have distinct instructions", () => {
  const google = plan(["google"], "web", "custom");
  assert.match(google.markdown, /renderButton\(\)/);
  assert.match(google.markdown, /authenticationEvents/);
  assert.doesNotMatch(google.markdown, /GoogleSignInAdapter/);
  const hosted = plan(["google", "kakao", "apple", "naver"], "ios", "supabase");
  assert.deepEqual(Array.from(hosted.rows, row => row.modules.join("+")), [
    "supabase", "supabase", "supabase", "",
  ]);
  assert.match(hosted.markdown, /launchOAuth\(OAuthProvider.kakao/);
  assert.match(hosted.markdown, /signedInSessions/);
  assert.doesNotMatch(hosted.markdown, /OAuthProvider.naver/);
  assert.match(plan(["apple"], "android", "custom").markdown, /WebAuthenticationOptions/);
});

test("keeps service connections, unknown purposes and undecided apps explicit in both languages", () => {
  for (const locale of ["ko", "en"]) {
    const { rows, markdown } = plan(["notion", "nintendo", "github", "google"], "web", "undecided", locale);
    assert.ok(rows.every(row => row.modules.length === 0));
    assert.match(markdown, /handleNotionPressed/);
    assert.match(markdown, /developers.notion.com/);
    assert.match(markdown, locale === "ko" ? /워크스페이스/ : /workspace/);
    assert.match(markdown, locale === "ko" ? /미확인/ : /Unverified/);
    assert.match(markdown, locale === "ko" ? /미정/ : /Undecided/);
    assert.doesNotMatch(markdown, /undefined|\[object Object\]/);
  }
});
