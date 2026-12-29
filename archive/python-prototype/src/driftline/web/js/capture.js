import { api } from "./api.js";
import { el } from "./dom.js";
import { STATE_META, TEMP_SCALE_COLORS, temperatureWord } from "./format.js";

const DEFAULT_READOUT =
  "Unset by default. Set it only if you want to remember how this felt.";

export function initCapture({ onCaptured } = {}) {
  const form = document.getElementById("capture-form");
  const input = document.getElementById("capture-input");
  const tempScale = document.getElementById("temp-scale");
  const readout = document.getElementById("temp-readout");
  const submit = document.getElementById("capture-submit");
  const submitLabel = submit.querySelector(".btn-capture-label");
  const status = document.getElementById("capture-status");
  if (!form || !input || !tempScale || !readout || !submit || !status) {
    return;
  }
  const tempButtons = [...tempScale.querySelectorAll("[data-temp]")];
  let temperature = null;
  let busy = false;

  function renderTemperature() {
    for (const button of tempButtons) {
      const value = Number(button.dataset.temp);
      const selected = temperature === value;
      button.classList.toggle("is-selected", selected);
      button.setAttribute("aria-pressed", selected ? "true" : "false");
      button.style.setProperty("--temp-color", TEMP_SCALE_COLORS[value]);
    }
    if (temperature === null) {
      readout.textContent = DEFAULT_READOUT;
      readout.classList.remove("is-set");
    } else {
      readout.textContent = `Set to ${temperature} · ${temperatureWord(temperature)}. Tap it again to unset.`;
      readout.classList.add("is-set");
    }
  }

  function autoSize() {
    input.style.height = "auto";
    const next = Math.min(Math.max(input.scrollHeight + 2, 156), 320);
    input.style.height = `${next}px`;
  }

  function showCaptured(thought) {
    const meta = STATE_META[thought.state] || STATE_META.spark;
    status.classList.remove("is-error");
    status.classList.add("is-success");
    status.replaceChildren(
      el("span", { class: "status-dot", style: { background: meta.color } }),
      el("span", { text: "Landed. Read as " }),
      el("strong", { text: meta.label }),
      el("span", {
        text:
          thought.state_confidence !== null && thought.state_confidence !== undefined
            ? ` — inferred (${Math.round(thought.state_confidence * 100)}%). Recalibrate in the inspector anytime.`
            : " — inferred. Recalibrate in the inspector anytime.",
      }),
    );
  }

  function showError(message) {
    status.classList.remove("is-success");
    status.classList.add("is-error");
    status.replaceChildren(el("span", { text: message }));
  }

  function setBusy(nextBusy) {
    busy = nextBusy;
    submit.disabled = busy;
    submit.classList.toggle("is-busy", busy);
    submitLabel.textContent = busy ? "Capturing…" : "Capture thought";
    form.setAttribute("aria-busy", busy ? "true" : "false");
  }

  for (const button of tempButtons) {
    button.addEventListener("click", () => {
      const value = Number(button.dataset.temp);
      temperature = temperature === value ? null : value;
      renderTemperature();
    });
  }

  input.addEventListener("input", autoSize);

  input.addEventListener("keydown", (event) => {
    if (event.key === "Enter" && (event.metaKey || event.ctrlKey)) {
      event.preventDefault();
      form.requestSubmit();
    }
  });

  form.addEventListener("submit", async (event) => {
    event.preventDefault();
    if (busy) return;
    const content = input.value.trim();
    if (!content) {
      showError("Write something first — even a fragment is enough.");
      input.focus();
      return;
    }
    setBusy(true);
    try {
      const thought = await api.capture(content, temperature);
      input.value = "";
      temperature = null;
      renderTemperature();
      autoSize();
      showCaptured(thought);
      input.focus();
      if (onCaptured) {
        Promise.resolve(onCaptured(thought)).catch(() => {});
      }
    } catch (error) {
      showError(error.message || "Could not capture that thought.");
    } finally {
      setBusy(false);
    }
  });

  renderTemperature();
  autoSize();
}
