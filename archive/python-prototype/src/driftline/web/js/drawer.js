export function createInspector({ aside, eyebrow, body, closeButton, scrim }) {
  let isOpen = false;
  let lastFocus = null;

  function setOpen(nextOpen) {
    isOpen = nextOpen;
    aside.classList.toggle("is-open", isOpen);
    aside.setAttribute("aria-hidden", isOpen ? "false" : "true");
    aside.inert = !isOpen;
    scrim.classList.toggle("is-open", isOpen);
    document.body.classList.toggle("inspector-open", isOpen);
    if (!isOpen) {
      eyebrow.textContent = "";
      body.replaceChildren();
    }
  }

  function focusableElements() {
    return [
      ...aside.querySelectorAll(
        'button:not([disabled]), [href], input:not([disabled]), select:not([disabled]), textarea:not([disabled]), [tabindex]:not([tabindex="-1"])',
      ),
    ].filter((element) => element.getClientRects().length > 0);
  }

  function onKeydown(event) {
    if (!isOpen) return;
    if (event.key === "Escape") {
      event.preventDefault();
      close();
      return;
    }
    if (event.key !== "Tab") return;
    const focusable = focusableElements();
    if (focusable.length === 0) {
      event.preventDefault();
      closeButton.focus();
      return;
    }
    const first = focusable[0];
    const last = focusable[focusable.length - 1];
    if (event.shiftKey && document.activeElement === first) {
      event.preventDefault();
      last.focus();
    } else if (!event.shiftKey && document.activeElement === last) {
      event.preventDefault();
      first.focus();
    }
  }

  function close() {
    if (!isOpen) return;
    setOpen(false);
    const restore = lastFocus;
    lastFocus = null;
    if (restore && document.contains(restore) && typeof restore.focus === "function") {
      restore.focus({ preventScroll: true });
    }
  }

  function open(descriptor) {
    if (!isOpen) {
      const active = document.activeElement;
      lastFocus = active instanceof HTMLElement ? active : null;
      setOpen(true);
    }
    eyebrow.textContent = descriptor.eyebrow || "";
    body.replaceChildren();
    descriptor.render(body);
    body.scrollTop = 0;
    closeButton.focus({ preventScroll: true });
  }

  function update(descriptor) {
    if (!isOpen) return;
    const focusWasInBody = body.contains(document.activeElement);
    const scroll = body.scrollTop;
    eyebrow.textContent = descriptor.eyebrow || "";
    body.replaceChildren();
    descriptor.render(body);
    body.scrollTop = scroll;
    if (focusWasInBody) {
      closeButton.focus({ preventScroll: true });
    }
  }

  closeButton.addEventListener("click", close);
  scrim.addEventListener("click", close);
  document.addEventListener("keydown", onKeydown);
  setOpen(false);

  return {
    open,
    update,
    close,
    isOpen: () => isOpen,
  };
}
