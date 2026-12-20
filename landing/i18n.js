(() => {
  "use strict";
  const page = document.body.dataset.page;
  const initialLocale = new URLSearchParams(window.location.search).get("lang") === "ko" ? "ko" : "en";
  const toggle = document.querySelector("[data-language-toggle]");
  const tables = new Map();
  const defaults = JSON.parse(document.getElementById("chooser-defaults")?.textContent ?? "{}");
  const requests = new Map();
  let revision = 0;
  let failure;
  let resolveReady;

  function translate(key, locale = api.locale) {
    const table = tables.get(locale);
    return table?.[key] ?? defaults[key] ?? (table ? key : undefined);
  }

  function createChooserMessages(locale) {
    const message = (name, values = {}) =>
      (translate(`chooser.dynamic.${name}`, locale) ?? "").replace(
        /\{(\w+)\}/g, (token, key) => values[key] ?? token,
      );
    return {
      loading: message("loading"),
      catalogReady: (count) => message(count === 1 ? "catalogReadyOne" : "catalogReadyMany", { count }),
      catalogError: message("catalogError"),
      selected: (count) => message(count === 1 ? "selectedOne" : "selectedMany", { count }),
      empty: message("empty"),
      noSelection: message("noSelection"),
      reorderButton: (label, position, total) => message("reorderButton", { label, position, total }),
      movedTo: (name, position, total) => message("movedTo", { name, position, total }),
      dragStarted: (name, position, total) => message("dragStarted", { name, position, total }),
      dragDropped: (name, position, total) => message("dragDropped", { name, position, total }),
      dragCancelled: (name) => message("dragCancelled", { name }),
      copied: message("copied"),
      dartCopied: message("dartCopied"),
      copyFailed: message("copyFailed"),
      copyUnavailable: message("copyUnavailable"),
      downloadUnavailable: message("downloadUnavailable"),
      previewLabel: (name) => message("previewLabel", { name }),
      previewLabelWithAppearance: (name, appearance) =>
        message("previewLabelWithAppearance", { name, appearance }),
      officialAsset: message("officialAsset"),
      thirdPartyAsset: message("thirdPartyAsset"),
      reasonUnavailable: message("reasonUnavailable"),
      appearanceName: (appearance) => translate(`chooser.appearance.${appearance}`, locale),
      shapeName: (shape) => translate(`chooser.shape.${shape}`, locale),
      appearanceFallback: (requested, effective) => message("appearanceFallback", { requested, effective }),
      shapeRestricted: (shape, reasons) => message("shapeRestricted", { shape, reasons }),
      shapeUnverified: (shape, providers) => message("shapeUnverified", { shape, providers }),
      shapeSupported: (shape) => message("shapeSupported", { shape }),
      shapeFallback: (requested, effective) => message("shapeFallback", { requested, effective }),
      supportConditions: message("supportConditions"),
      shapeGroupRestricted: (shapes, providers) => message("shapeGroupRestricted", { shapes, providers }),
      shapeGroupUnverified: (shapes) => message("shapeGroupUnverified", { shapes }),
      shapeGroupSupported: message("shapeGroupSupported"),
      appearanceSupported: (appearance) => message("appearanceSupported", { appearance }),
      appearanceUnavailable: (appearance, providers) => message("appearanceUnavailable", { appearance, providers }),
      appearanceMixed: (appearance, supported, total, providers) =>
        message("appearanceMixed", { appearance, supported, total, providers }),
      appearanceGlobalFallback: (requested, effective) =>
        message("appearanceGlobalFallback", { requested, effective }),
      appearanceGroupEmpty: message("appearanceGroupEmpty"),
      appearanceGroupSupported: (appearance) => message("appearanceGroupSupported", { appearance }),
      appearanceGroupUnavailable: (appearance) => message("appearanceGroupUnavailable", { appearance }),
      appearanceGroupMixed: (appearance, supported, total) =>
        message("appearanceGroupMixed", { appearance, supported, total }),
      noCapabilityWarnings: message("noCapabilityWarnings"),
    };
  }

  function updateToggle(locale) {
    if (!toggle) return;
    const next = locale === "ko" ? "en" : "ko";
    const url = new URL(window.location.href);
    url.searchParams.set("lang", next);
    toggle.href = `${url.pathname}${url.search}${url.hash}`;
    toggle.lang = next;
    toggle.dataset.locale = next;
  }

  function updateDocumentLinks(locale) {
    document.querySelectorAll("a[href]").forEach((anchor) => {
      if (anchor === toggle || anchor.hasAttribute("download")) return;
      const href = anchor.getAttribute("href");
      if (!href || href.startsWith("#")) return;
      const url = new URL(href, document.baseURI);
      if (url.origin !== window.location.origin || !url.pathname.endsWith(".html")) return;
      url.searchParams.set("lang", locale);
      anchor.href = `${url.pathname}${url.search}${url.hash}`;
    });
    updateToggle(locale);
  }

  const bindings = [
    ["data-i18n", (node, value) => { node.textContent = value; }],
    ["data-i18n-html", (node, value) => { node.innerHTML = value; }],
    ["data-i18n-aria-label", (node, value) => node.setAttribute("aria-label", value)],
    ["data-i18n-placeholder", (node, value) => { node.placeholder = value; }],
    ["data-i18n-copy-name", (node, value) => { node.dataset.copyName = value; }],
  ];

  async function load(locale) {
    const response = await fetch(`locales/${page}.${locale}.json`, {
      signal: AbortSignal.timeout(10000),
    });
    if (!response.ok) throw new Error(`Translation request failed: ${response.status}`);
    const table = await response.json();
    const required = [`meta.${page}.title`, `meta.${page}.description`];
    for (const [attribute] of bindings) {
      document.querySelectorAll(`[${attribute}]`).forEach((node) => {
        required.push(node.getAttribute(attribute));
      });
    }
    if (required.some((key) => typeof table?.[key] !== "string")) {
      throw new Error(`Incomplete translations for ${page}.${locale}`);
    }
    tables.set(locale, table);
  }

  function showRetry(locale, options) {
    const ko = locale === "ko";
    failure = document.createElement("div");
    failure.lang = locale;
    failure.setAttribute("role", "alert");
    const retry = document.createElement("button");
    retry.type = "button";
    retry.textContent = ko ? "다시 시도" : "Retry";
    retry.addEventListener("click", () => setLocale(locale, options));
    failure.append(ko ? "번역을 불러오지 못했습니다. " : "Could not load translations. ", retry);
    document.body.prepend(failure);
    retry.focus();
  }

  async function setLocale(locale, options = {}) {
    if (locale !== "en" && locale !== "ko") return false;
    const current = ++revision;
    failure?.remove();
    failure = null;
    if (!tables.has(locale)) {
      if (!requests.has(locale)) {
        requests.set(locale, load(locale).finally(() => requests.delete(locale)));
      }
      try {
        await requests.get(locale);
      } catch (error) {
        if (current === revision) {
          console.error(error);
          showRetry(locale, options);
        }
        return false;
      }
    }
    if (current !== revision) return false;

    api.locale = locale;
    if (page === "chooser") api.chooserMessages = createChooserMessages(locale);
    document.documentElement.lang = locale;
    document.body.dataset.locale = locale;
    document.title = translate(`meta.${page}.title`);
    document.querySelector('meta[name="description"]')?.setAttribute("content", translate(`meta.${page}.description`));
    for (const [attribute, apply] of bindings) {
      document.querySelectorAll(`[${attribute}]`).forEach((node) => {
        apply(node, translate(node.getAttribute(attribute)));
      });
    }
    if (options.updateHistory !== false) {
      const url = new URL(window.location.href);
      url.searchParams.set("lang", locale);
      window.history.replaceState(window.history.state, "", url);
    }
    updateDocumentLinks(locale);
    if (options.dispatch !== false) {
      window.dispatchEvent(new CustomEvent("languagechange", { detail: { locale } }));
    }
    if (resolveReady) {
      resolveReady(api);
      resolveReady = null;
      // The fragment may have been positioned before translated content existed.
      const hash = window.location.hash;
      if (hash) document.getElementById(hash.slice(1))?.scrollIntoView({ block: "start" });
    }
    return true;
  }

  const api = {
    locale: initialLocale,
    ready: new Promise((resolve) => { resolveReady = resolve; }),
    chooserMessages: page === "chooser" ? createChooserMessages(initialLocale) : undefined,
    t: translate,
    setLocale,
  };
  window.siteI18n = api;
  document.addEventListener("click", (event) => {
    if (!event.target.closest("[data-language-toggle]") || event.defaultPrevented ||
        event.ctrlKey || event.metaKey || event.shiftKey || event.altKey) return;
    event.preventDefault();
    setLocale(toggle.dataset.locale);
  });
  window.addEventListener("hashchange", () => updateToggle(api.locale));
  updateDocumentLinks(initialLocale);
  setLocale(initialLocale, { updateHistory: false });
})();
