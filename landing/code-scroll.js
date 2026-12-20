for (const block of document.querySelectorAll(".code-panel > pre, .handoff-details > pre")) {
  const update = () => {
    const remaining = block.scrollWidth - block.clientWidth - block.scrollLeft;
    block.parentElement.classList.toggle("can-scroll-right", remaining > 1);
  };
  block.addEventListener("scroll", update, { passive: true });
  new ResizeObserver(update).observe(block);
  new MutationObserver(update).observe(block, { childList: true, subtree: true });
}
