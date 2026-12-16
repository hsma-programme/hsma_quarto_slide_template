// "View code" buttons (added by show-code.lua) open one shared overlay
// showing the button's data-code text, with a copy button.
(function () {
  let overlay, dialog, codeEl, copyBtn, closeBtn, lastFocus;

  function build() {
    overlay = document.createElement("div");
    overlay.className = "show-code-overlay";
    overlay.hidden = true;
    overlay.innerHTML =
      '<div class="show-code-dialog" role="dialog" aria-modal="true" aria-label="Code for this slide">' +
      '<div class="show-code-toolbar">' +
      '<span class="show-code-title">Code for this slide</span>' +
      '<button type="button" class="show-code-copy">Copy</button>' +
      '<button type="button" class="show-code-close" aria-label="Close">&#x2715;</button>' +
      "</div>" +
      '<pre class="show-code-pre"><code></code></pre>' +
      "</div>";
    // On <body>, not inside .reveal: the slides are scaled with a CSS
    // transform, and reveal.js's own `pre`/`button` styles would leak in.
    document.body.appendChild(overlay);
    dialog = overlay.querySelector(".show-code-dialog");
    codeEl = overlay.querySelector("code");
    copyBtn = overlay.querySelector(".show-code-copy");
    closeBtn = overlay.querySelector(".show-code-close");

    overlay.addEventListener("click", (e) => {
      if (e.target === overlay) close();
    });
    closeBtn.addEventListener("click", close);
    copyBtn.addEventListener("click", async () => {
      const ok = await copy(codeEl.textContent);
      copyBtn.textContent = ok ? "Copied!" : "Select the code and press Ctrl+C";
      setTimeout(() => (copyBtn.textContent = "Copy"), 2000);
    });
  }

  async function copy(text) {
    try {
      await navigator.clipboard.writeText(text);
      return true;
    } catch (_) {
      // navigator.clipboard is unavailable outside a secure context, e.g.
      // when the deck is opened straight from disk (file://).
      const area = document.createElement("textarea");
      area.value = text;
      area.style.position = "fixed";
      area.style.opacity = "0";
      document.body.appendChild(area);
      area.select();
      let ok = false;
      try {
        ok = document.execCommand("copy");
      } catch (_) {}
      area.remove();
      return ok;
    }
  }

  // Registered on window in the capture phase, so it runs before reveal.js's
  // document-level key handler: stopping the event here keeps arrow keys,
  // Esc (overview), chalkboard shortcuts etc. from acting on the deck behind
  // the overlay. Default actions (Tab, Ctrl+C) still happen.
  function onKey(e) {
    e.stopPropagation();
    if (e.key === "Escape") {
      e.preventDefault();
      close();
    } else if ((e.ctrlKey || e.metaKey) && e.key.toLowerCase() === "a") {
      e.preventDefault();
      window.getSelection().selectAllChildren(codeEl);
    }
  }

  function classes(btn) {
    return (btn.dataset.class || "").split(/\s+/).filter(Boolean);
  }

  // The overlay is shared, so each opening resets it to the button's styling:
  // classes on the overlay (so they can restyle the backdrop too), inline CSS
  // on the dialog.
  function open(btn) {
    if (!overlay) build();
    overlay.className = "show-code-overlay";
    overlay.classList.add(...classes(btn));
    dialog.style.cssText = btn.dataset.style || "";
    codeEl.textContent = btn.dataset.code;
    lastFocus = document.activeElement;
    overlay.hidden = false;
    window.addEventListener("keydown", onKey, true);
    closeBtn.focus();
  }

  function close() {
    overlay.hidden = true;
    window.removeEventListener("keydown", onKey, true);
    if (lastFocus) lastFocus.focus();
  }

  // Several marked divs on one slide each get a button; keep the first and
  // give it all of their code (and styling), so a slide only ever shows one
  // button.
  function mergeButtons() {
    const bySlide = new Map();
    document.querySelectorAll(".reveal .show-code-btn").forEach((btn) => {
      const slide = btn.closest("section");
      if (!bySlide.has(slide)) bySlide.set(slide, []);
      bySlide.get(slide).push(btn);
    });
    bySlide.forEach((buttons) => {
      if (buttons.length < 2) return;
      const first = buttons[0];
      first.dataset.code = buttons.map((b) => b.dataset.code).join("\n\n");
      const cls = [...new Set(buttons.flatMap(classes))].join(" ");
      const style = [...new Set(buttons.map((b) => b.dataset.style).filter(Boolean))].join("; ");
      if (cls) first.dataset.class = cls;
      if (style) first.dataset.style = style;
      buttons.slice(1).forEach((b) => b.remove());
    });
  }

  document.addEventListener("click", (e) => {
    const btn = e.target.closest(".show-code-btn");
    if (!btn) return;
    e.preventDefault();
    e.stopPropagation();
    open(btn);
  });

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", mergeButtons);
  } else {
    mergeButtons();
  }
})();
