const resetTimers = new WeakMap();
const copyStateVersions = new WeakMap();
const copyRequestVersions = new WeakMap();

function translated(key, fallback) {
  return window.siteI18n?.t(key) ?? fallback;
}
function setCopyState(button, state, label, message) {
  const labelElement = button.querySelector(".copy-button__label");
  const statusElement = button
    .closest(".copy-control")
    .querySelector(".copy-status");
  const version = (copyStateVersions.get(button) ?? 0) + 1;
  copyStateVersions.set(button, version);

  button.classList.add("is-swapping");
  requestAnimationFrame(() => {
    if (copyStateVersions.get(button) !== version) return;
    button.classList.remove(
      "is-copying",
      "is-copied",
      "is-failed",
      "is-swapping",
    );
    button.classList.add(`is-${state}`);
    labelElement.textContent = label;
    statusElement.textContent = message;
    statusElement.dataset.state =
      state === "copied" ? "success" : state === "failed" ? "error" : "";
  });
}

function selectForManualCopy(target) {
  const selection = window.getSelection();
  const range = document.createRange();

  selection.removeAllRanges();
  range.selectNodeContents(target);
  selection.addRange(range);
  target.closest("pre").focus();
}

function scheduleReset(button) {
  const existingTimer = resetTimers.get(button);
  if (existingTimer) {
    window.clearTimeout(existingTimer);
  }

  const timer = window.setTimeout(() => {
    setCopyState(button, "ready", button.dataset.defaultLabel, "");
    resetTimers.delete(button);
  }, 2400);
  resetTimers.set(button, timer);
}

async function copyTarget(button) {
  const target = document.getElementById(button.dataset.copyTarget);
  const copyName = button.dataset.copyName;
  const requestVersion = (copyRequestVersions.get(button) ?? 0) + 1;
  copyRequestVersions.set(button, requestVersion);

  if (!target) {
    setCopyState(
      button,
      "failed",
      translated("copy.missingLabel", "Unavailable"),
      translated("copy.missing", "Copy source is missing."),
    );
    scheduleReset(button);
    return;
  }

  setCopyState(
    button,
    "copying",
    translated("copy.copying", "Copying…"),
    "",
  );

  try {
    if (!navigator.clipboard?.writeText) {
      throw new Error("Clipboard API unavailable");
    }

    await navigator.clipboard.writeText(target.textContent);
    if (copyRequestVersions.get(button) !== requestVersion) return;
    window.getSelection()?.removeAllRanges();
    setCopyState(
      button,
      "copied",
      translated("copy.copied", "Copied"),
      translated(
        button.dataset.copySuccessKey,
        `${copyName} copied to clipboard.`,
      ),
    );
  } catch {
    if (copyRequestVersions.get(button) !== requestVersion) return;
    selectForManualCopy(target);
    setCopyState(
      button,
      "failed",
      translated("copy.failed", "Select text"),
      translated(
        "copy.failure",
        "Copy failed. The source text is selected; copy it manually.",
      ),
    );
  }

  scheduleReset(button);
}

document.querySelectorAll("[data-copy-target]").forEach((button) => {
  button.dataset.defaultLabel = button
    .querySelector(".copy-button__label")
    .textContent;
  button.addEventListener("click", () => copyTarget(button));
});

window.addEventListener("languagechange", () => {
  document.querySelectorAll("[data-copy-target]").forEach((button) => {
    const timer = resetTimers.get(button);
    if (timer) window.clearTimeout(timer);
    resetTimers.delete(button);
    copyStateVersions.set(button, (copyStateVersions.get(button) ?? 0) + 1);
    copyRequestVersions.set(
      button,
      (copyRequestVersions.get(button) ?? 0) + 1,
    );
    button.classList.remove(
      "is-copying",
      "is-copied",
      "is-failed",
      "is-swapping",
    );
    button.dataset.defaultLabel = button.querySelector(
      ".copy-button__label",
    ).textContent;
    const status = button.closest(".copy-control").querySelector(".copy-status");
    status.textContent = "";
    status.dataset.state = "";
  });
});

function openProviderDetail(target, { focus = false } = {}) {
  if (
    !(target instanceof HTMLDetailsElement) ||
    !target.classList.contains("provider-detail")
  ) {
    return;
  }

  target.open = true;
  window.setTimeout(() => {
    window.scrollTo({
      top: target.getBoundingClientRect().top + window.scrollY,
      behavior: "instant",
    });
    if (focus) {
      target.querySelector("summary")?.focus({ preventScroll: true });
    }
  }, 0);
}

function openProviderFromHash() {
  const id = decodeURIComponent(window.location.hash.slice(1));
  if (!id) return;
  openProviderDetail(document.getElementById(id));
}

document
  .querySelectorAll('.provider-index a[href^="#"]')
  .forEach((providerLink) => {
    providerLink.addEventListener("click", () => {
      const id = decodeURIComponent(providerLink.hash.slice(1));
      openProviderDetail(document.getElementById(id), { focus: true });
    });
  });

window.addEventListener("hashchange", openProviderFromHash);

window.siteI18n.ready.then(openProviderFromHash);
