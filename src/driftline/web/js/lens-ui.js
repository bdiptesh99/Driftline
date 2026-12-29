import { el, svg } from "./dom.js";

export function emptyState(title, message) {
  return el(
    "div",
    { class: "empty-state" },
    el(
      "div",
      { class: "empty-orb", "aria-hidden": "true" },
      el("span", { class: "empty-orb-dot" }),
    ),
    el("h4", { class: "empty-title", text: title }),
    el("p", { class: "empty-message", text: message }),
  );
}

export function legendItem(color, label, variant = "dot") {
  if (variant === "ring") {
    return el(
      "span",
      { class: "legend-item" },
      el("span", {
        class: "legend-marker legend-marker--ring",
        style: { borderColor: color },
        "aria-hidden": "true",
      }),
      label,
    );
  }
  if (variant === "diamond") {
    return el(
      "span",
      { class: "legend-item" },
      el("span", {
        class: "legend-marker legend-marker--diamond",
        style: { background: color },
        "aria-hidden": "true",
      }),
      label,
    );
  }
  if (variant === "line-dotted" || variant === "line-solid") {
    return el(
      "span",
      { class: "legend-item" },
      el("span", {
        class: `legend-line legend-line--${variant === "line-dotted" ? "dotted" : "solid"}`,
        style: { borderColor: color },
        "aria-hidden": "true",
      }),
      label,
    );
  }
  return el(
    "span",
    { class: "legend-item" },
    el("span", {
      class: "legend-marker",
      style: { background: color },
      "aria-hidden": "true",
    }),
    label,
  );
}

export function loadingState(message = "Reading the last 30 days…") {
  return el(
    "div",
    { class: "loading-state", role: "status" },
    el("span", { class: "loading-orbit", "aria-hidden": "true" }),
    el("span", { class: "loading-text", text: message }),
  );
}

export function errorState(message, onRetry) {
  return el(
    "div",
    { class: "error-state", role: "alert" },
    el("h4", { class: "empty-title", text: "The lens couldn't settle." }),
    el("p", { class: "empty-message", text: message }),
    el(
      "button",
      { type: "button", class: "btn-quiet", onclick: onRetry },
      "Try again",
    ),
  );
}

export function stateDot(color, extraClass = "") {
  return svg("circle", {
    r: 4,
    fill: color,
    class: `svg-dot ${extraClass}`.trim(),
  });
}
