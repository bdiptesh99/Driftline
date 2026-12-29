import { api } from "./api.js";
import { initCapture } from "./capture.js";
import { createInspector } from "./drawer.js";
import { el } from "./dom.js";
import { LENSES, STATE_META, formatDateTime } from "./format.js";
import {
  renderClusterView,
  renderEdgeView,
  renderListView,
  renderThoughtView,
} from "./inspector.js";
import { errorState, loadingState } from "./lens-ui.js";
import { mountGravity } from "./lenses/gravity.js";
import { mountHeadspace } from "./lenses/headspace.js";
import { mountTemperature } from "./lenses/temperature.js";
import { mountTrajectory } from "./lenses/trajectory.js";

const canvas = document.getElementById("lens-canvas");
const panelEl = document.getElementById("lens-panel");
const headingEl = document.getElementById("lens-heading");
const subEl = document.getElementById("lens-sub");
const captionEl = document.getElementById("lens-caption");
const healthPills = document.getElementById("health-pills");
const toastEl = document.getElementById("toast");
const scrim = document.getElementById("scrim");
const tabList = document.querySelector(".lens-tabs");
const tabs = tabList ? [...tabList.querySelectorAll("[data-lens]")] : [];

const LENS_MOUNTERS = {
  gravity: mountGravity,
  trajectory: mountTrajectory,
  temperature: mountTemperature,
  headspace: mountHeadspace,
};

const store = {
  lens: "gravity",
  days: 30,
  health: null,
  thoughts: [],
  thoughtsById: new Map(),
  edges: [],
  lensData: null,
  lensDataLens: null,
  focusClusterId: null,
};

let selection = null;
let cleanupLens = null;
let loadSequence = 0;
let toastTimer = 0;

const inspector = createInspector({
  aside: document.getElementById("inspector"),
  eyebrow: document.getElementById("inspector-eyebrow"),
  body: document.getElementById("inspector-body"),
  closeButton: document.getElementById("inspector-close"),
  scrim,
});

function notify(message, { error = false } = {}) {
  toastEl.textContent = message;
  toastEl.classList.toggle("is-error", Boolean(error));
  toastEl.classList.add("is-visible");
  window.clearTimeout(toastTimer);
  toastTimer = window.setTimeout(() => toastEl.classList.remove("is-visible"), 2800);
}

function applyCoreData(thoughts, edges) {
  store.thoughts = thoughts;
  store.thoughtsById = new Map(thoughts.map((thought) => [thought.id, thought]));
  store.edges = edges;
}

function destroyLens() {
  if (cleanupLens) {
    try {
      cleanupLens();
    } catch (error) {
      console.error("Lens cleanup failed", error);
    }
    cleanupLens = null;
  }
}

function renderLensLoading(message) {
  destroyLens();
  canvas.replaceChildren(loadingState(message));
}

function renderStageError(error) {
  destroyLens();
  canvas.replaceChildren(
    errorState(
      error?.message || "Something went wrong while reading your thoughts.",
      () => {
        refreshAll({ showLoading: true });
      },
    ),
  );
}

function renderLens() {
  destroyLens();
  canvas.replaceChildren();
  const lens = store.lens;
  if (store.lensDataLens !== lens || !store.lensData) return;
  const mounter = LENS_MOUNTERS[lens];
  if (!mounter) return;
  const ctx = {
    data: store.lensData,
    thoughtsById: store.thoughtsById,
    edges: store.edges,
    focusClusterId: store.focusClusterId,
    actions,
  };
  try {
    cleanupLens = mounter(canvas, ctx) || null;
  } catch (error) {
    console.error("Lens render failed", error);
    renderStageError(error);
  }
}

async function refreshAll({ showLoading = false } = {}) {
  const sequence = ++loadSequence;
  const lens = store.lens;
  if (showLoading) renderLensLoading("Reading the last 30 days…");
  try {
    const [thoughts, edges, lensData] = await Promise.all([
      api.thoughts(),
      api.edges(),
      api.lens(lens, store.days),
    ]);
    if (sequence !== loadSequence) return false;
    applyCoreData(thoughts, edges);
    if (lens === store.lens) {
      store.lensData = lensData;
      store.lensDataLens = lens;
      renderLens();
    }
    rerenderInspector();
    return true;
  } catch (error) {
    if (sequence !== loadSequence) return false;
    if (store.lensDataLens === store.lens && store.lensData) {
      notify(error.message || "Could not refresh the lens.", { error: true });
    } else {
      renderStageError(error);
    }
    return false;
  }
}

async function switchLens(lensName) {
  if (!LENSES[lensName] || store.lens === lensName) return;
  store.lens = lensName;
  store.lensData = null;
  store.lensDataLens = null;
  updateTabs();
  updateLensCopy();
  const sequence = ++loadSequence;
  renderLensLoading(`Opening ${LENSES[lensName].label}…`);
  try {
    const lensData = await api.lens(lensName, store.days);
    if (sequence !== loadSequence || store.lens !== lensName) return;
    store.lensData = lensData;
    store.lensDataLens = lensName;
    renderLens();
  } catch (error) {
    if (sequence !== loadSequence) return;
    renderStageError(error);
  }
}

function updateTabs() {
  for (const tab of tabs) {
    const active = tab.dataset.lens === store.lens;
    tab.classList.toggle("is-active", active);
    tab.setAttribute("aria-selected", active ? "true" : "false");
    tab.tabIndex = active ? 0 : -1;
  }
  panelEl.setAttribute("aria-labelledby", `tab-${store.lens}`);
}

function updateLensCopy() {
  const meta = LENSES[store.lens];
  if (!meta) return;
  headingEl.textContent = meta.heading;
  subEl.textContent = meta.sub;
  captionEl.textContent = meta.caption;
}

function inspectorDescriptor(currentSelection) {
  if (!currentSelection) return null;
  if (currentSelection.type === "thought") {
    const thought = store.thoughtsById.get(currentSelection.id);
    if (!thought) return null;
    return {
      eyebrow: `Thought · ${formatDateTime(thought.created_at)}`,
      render: (body) =>
        renderThoughtView(body, {
          thought,
          edges: store.edges,
          thoughtsById: store.thoughtsById,
          actions,
        }),
    };
  }
  if (currentSelection.type === "edge") {
    const edge = store.edges.find((item) => item.id === currentSelection.id);
    if (!edge) return null;
    const status =
      edge.status === "suggested"
        ? "Suggested"
        : edge.status === "accepted"
          ? "Accepted"
          : "Dismissed";
    return {
      eyebrow: `Link · ${status}`,
      render: (body) =>
        renderEdgeView(body, {
          edge,
          thoughtsById: store.thoughtsById,
          actions,
        }),
    };
  }
  if (currentSelection.type === "cluster") {
    const cluster = currentSelection.data;
    const size = cluster.size ?? (cluster.thought_ids || []).length;
    return {
      eyebrow: `Cluster · ${size} ${size === 1 ? "thought" : "thoughts"}`,
      render: (body) =>
        renderClusterView(body, {
          cluster,
          thoughtsById: store.thoughtsById,
          actions,
        }),
    };
  }
  if (currentSelection.type === "list") {
    return {
      eyebrow: "Held quietly",
      render: (body) =>
        renderListView(body, {
          ...currentSelection.data,
          thoughtsById: store.thoughtsById,
          actions,
        }),
    };
  }
  return null;
}

function select(next) {
  selection = next;
  const descriptor = inspectorDescriptor(selection);
  if (!descriptor) {
    selection = null;
    inspector.close();
    return;
  }
  inspector.open(descriptor);
}

function rerenderInspector() {
  if (!selection || !inspector.isOpen()) return;
  const descriptor = inspectorDescriptor(selection);
  if (!descriptor) {
    selection = null;
    inspector.close();
    return;
  }
  inspector.update(descriptor);
}

const actions = {
  openThought: (thoughtId) => select({ type: "thought", id: thoughtId }),
  openEdge: (edgeId) => select({ type: "edge", id: edgeId }),
  openCluster: (cluster) => select({ type: "cluster", data: cluster }),
  openList: ({ title, note, thoughtIds }) =>
    select({ type: "list", data: { title, note, thoughtIds } }),
  setFocusCluster: (clusterId) => {
    store.focusClusterId = clusterId;
  },
  notify,
  setState: async (thoughtId, state) => {
    const updated = await api.setState(thoughtId, state);
    if (!(await refreshAll())) {
      throw new Error("State saved, but the lens could not refresh. Reopen this thought to see it.");
    }
    notify(`State set to ${(STATE_META[updated.state] || STATE_META.spark).label}.`);
    return updated;
  },
  acceptEdge: async (edgeId) => {
    const updated = await api.acceptEdge(edgeId);
    if (!(await refreshAll())) {
      throw new Error("Link saved, but the lens could not refresh. Reopen this link to see it.");
    }
    notify("Link accepted.");
    return updated;
  },
  rejectEdge: async (edgeId) => {
    const updated = await api.rejectEdge(edgeId);
    if (!(await refreshAll())) {
      throw new Error("Link saved, but the lens could not refresh. Reopen this link to see it.");
    }
    notify("Link dismissed.");
    return updated;
  },
};

function renderHealth() {
  const health = store.health;
  if (!health) return;
  const provider =
    health.llm_provider === "noop" ? "no cloud model" : health.llm_provider;
  healthPills.replaceChildren(
    el(
      "span",
      { class: "health-pill" },
      el("span", { class: "health-dot", "aria-hidden": "true" }),
      "Local only",
    ),
    el("span", { class: "health-pill", text: health.inference_version }),
    el("span", { class: "health-pill health-pill--muted", text: provider }),
  );
}

async function loadHealth() {
  try {
    store.health = await api.health();
    renderHealth();
  } catch {
    healthPills.replaceChildren(
      el(
        "span",
        { class: "health-pill health-pill--error" },
        el("span", { class: "health-dot", "aria-hidden": "true" }),
        "local server not reachable",
      ),
    );
  }
}

function setupTabs() {
  tabs.forEach((tab, index) => {
    tab.addEventListener("click", () => switchLens(tab.dataset.lens));
    tab.addEventListener("keydown", (event) => {
      let nextIndex = null;
      if (event.key === "ArrowRight") nextIndex = (index + 1) % tabs.length;
      else if (event.key === "ArrowLeft") nextIndex = (index - 1 + tabs.length) % tabs.length;
      else if (event.key === "Home") nextIndex = 0;
      else if (event.key === "End") nextIndex = tabs.length - 1;
      if (nextIndex === null) return;
      event.preventDefault();
      const nextTab = tabs[nextIndex];
      nextTab.focus();
      switchLens(nextTab.dataset.lens);
    });
  });
}

setupTabs();
updateTabs();
updateLensCopy();
initCapture({ onCaptured: () => refreshAll() });
loadHealth();
refreshAll({ showLoading: true });
