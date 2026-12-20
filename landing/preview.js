(() => {
  "use strict";
  const surface = document.querySelector(".preview-surface");
  if (!surface) return;
  const retry = document.querySelector("[data-preview-retry]");
  let frame;
  let ready = false;
  let latest;
  let revision = 0;
  let timer;
  let visible = false;
  let scheduled = false;
  let revealOnLayout;

  function finishOrder() {
    surface.classList.remove("is-order-pending");
    const target = revealOnLayout;
    revealOnLayout = null;
    if (target && target === document.activeElement && surface.contains(target)) {
      target.scrollIntoView({ block: "nearest", inline: "nearest" });
    }
  }

  function fallback() {
    clearTimeout(timer);
    surface.classList.remove("is-flutter");
    const previous = frame;
    frame = null;
    previous?.remove();
    ready = false;
    retry.hidden = !latest.items.length;
    finishOrder();
  }

  function send() {
    if (!ready || !latest.items.length) return;
    frame.contentWindow.postMessage(latest, location.origin);
    clearTimeout(timer);
    timer = setTimeout(fallback, 10000);
  }

  function start() {
    if (frame || !latest?.items.length) return;
    observer.disconnect();
    retry.hidden = true;
    frame = document.createElement("iframe");
    frame.src = "preview/index.html";
    frame.tabIndex = -1;
    frame.title = "Flutter";
    frame.setAttribute("aria-hidden", "true");
    frame.addEventListener("error", (event) => {
      if (event.target === frame) fallback();
    }, { once: true });
    surface.prepend(frame);
    timer = setTimeout(fallback, 20000);
  }

  function syncBounds(bounds) {
    const items = surface.querySelectorAll("[data-preview-id]");
    if (!Array.isArray(bounds) || bounds.length !== items.length || !items.length) return;
    for (const [index, item] of items.entries()) {
      const rect = bounds[index];
      if (!Array.isArray(rect) || rect.length !== 4 || !rect.every(Number.isFinite) ||
          rect[2] <= 0 || rect[3] <= 0 || item.dataset.previewId !== latest.items[index].id) {
        return;
      }
    }
    let bottom = 0;
    for (const [index, item] of items.entries()) {
      const rect = bounds[index];
      for (const [i, key] of ["x", "y", "w", "h"].entries()) {
        item.style.setProperty(`--${key}`, `${rect[i]}px`);
      }
      item.dataset.measured = "";
      bottom = Math.max(bottom, rect[1] + rect[3]);
    }
    clearTimeout(timer);
    frame.style.height = `${Math.ceil(bottom)}px`;
    surface.classList.add("is-flutter");
    finishOrder();
  }

  window.addEventListener("message", ({ source, origin, data }) => {
    if (!frame || source !== frame.contentWindow || origin !== location.origin) return;
    if (data?.type === "preview:ready") {
      ready = true;
      send();
    } else if (ready && data?.revision === latest.revision) {
      if (data.type === "preview:layout") syncBounds(data.bounds);
      if (data.type === "preview:error") fallback();
    }
  });

  retry.addEventListener("click", start);
  function startIfVisible() {
    scheduled = false;
    if (!visible || !retry.hidden) return;
    const bounds = surface.getBoundingClientRect();
    if (bounds.height && bounds.width && bounds.bottom > 0 && bounds.top < window.innerHeight) {
      start();
    }
  }

  const observer = new IntersectionObserver((entries) => {
    visible = entries.at(-1).isIntersecting;
    if (!visible || scheduled) return;
    scheduled = true;
    if ("requestIdleCallback" in window) {
      window.requestIdleCallback(startIfVisible, { timeout: 1500 });
    } else {
      requestAnimationFrame(() => requestAnimationFrame(startIfVisible));
    }
  });

  window.updateButtonPreview = (selection, { reordered, keyboardTarget } = {}) => {
    latest = { ...selection, type: "preview:render", revision: ++revision };
    const live = surface.classList.contains("is-flutter");
    if (live && reordered) surface.classList.add("is-order-pending");
    revealOnLayout = live ? keyboardTarget : null;
    // Flutter keeps painting the previous list while the new logos load.
    // Switching to HTML in between changes the font, geometry and scroll range.
    retry.textContent = selection.locale === "ko"
      ? "HTML 미리보기 사용 중 · Flutter 다시 불러오기"
      : "Showing HTML preview · Retry Flutter";
    if (!selection.items.length) {
      surface.classList.remove("is-flutter");
      finishOrder();
      visible = false;
      observer.disconnect();
      if (!ready) fallback();
      else clearTimeout(timer);
      return;
    }
    if (!frame && retry.hidden) observer.observe(surface);
    send();
  };
})();
