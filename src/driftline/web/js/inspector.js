import { el } from "./dom.js";
import {
  BAND_META,
  EDGE_META,
  STATE_META,
  STATE_ORDER,
  formatDateTime,
  formatTemperature,
  pluralize,
  snippet,
  temperatureBand,
  temperatureWord,
} from "./format.js";

function statePill(state) {
  const meta = STATE_META[state] || STATE_META.spark;
  return el(
    "span",
    { class: `state-pill state-pill--${state}` },
    el("span", {
      class: "state-pill-dot",
      style: { background: meta.color },
      "aria-hidden": "true",
    }),
    meta.label,
  );
}

function detailLabel(text) {
  return el("p", { class: "detail-label", text });
}

function thoughtCard(thought, { onOpen, caption = null }) {
  const children = [
    el(
      "span",
      { class: "mini-thought-top" },
      statePill(thought.state),
      el("span", { class: "mini-thought-date", text: formatDateTime(thought.created_at) }),
    ),
  ];
  if (caption) {
    children.push(el("span", { class: "mini-thought-caption", text: caption }));
  }
  children.push(el("span", { class: "mini-thought-content", text: thought.content }));
  if (thought.temperature !== null && thought.temperature !== undefined) {
    children.push(
      el("span", {
        class: "mini-thought-meta",
        text: `Temperature ${thought.temperature} / 5 · ${temperatureWord(thought.temperature)} · self-reported`,
      }),
    );
  }
  return el(
    "button",
    { type: "button", class: "mini-thought", onclick: () => onOpen(thought.id) },
    ...children,
  );
}

function relationLabel(edge, thoughtId) {
  if (edge.kind === "echoes") return "Echoes another thought";
  if (edge.kind === "rubs_against") return "Rubs against another thought";
  if (edge.kind === "pulls_toward") {
    return edge.from_thought_id === thoughtId
      ? "Pulls toward a later decision"
      : "Pulled toward by an earlier thought";
  }
  if (edge.kind === "steadies") {
    return edge.from_thought_id === thoughtId
      ? "Steadies an earlier tension"
      : "Steadied by a later reflection";
  }
  return EDGE_META[edge.kind]?.label || "Linked";
}

function edgeRoles(kind) {
  switch (kind) {
    case "steadies":
      return ["Steadying reflection", "Tension it calms"];
    case "pulls_toward":
      return ["Earlier pull", "Later direction"];
    case "rubs_against":
      return ["One side", "Rubs against"];
    case "echoes":
    default:
      return ["Echo", "Echoes with"];
  }
}

export function renderThoughtView(body, { thought, edges, thoughtsById, actions }) {
  body.replaceChildren();
  const meta = STATE_META[thought.state] || STATE_META.spark;
  body.appendChild(
    el("h3", { class: "inspector-title", id: "inspector-title", text: "Captured thought" }),
  );
  body.appendChild(el("p", { class: "thought-content", text: thought.content }));

  body.appendChild(
    el(
      "div",
      { class: "thought-state-row" },
      statePill(thought.state),
      el("span", { class: "thought-state-blurb", text: meta.blurb }),
    ),
  );

  const stateSection = el("section", { class: "inspector-section" });
  stateSection.appendChild(detailLabel("State"));
  if (thought.state_origin === "inferred") {
    stateSection.appendChild(
      el("p", {
        class: "detail-note",
        text: `The lens read this as ${meta.label} with ${Math.round(
          Number(thought.state_confidence ?? 0) * 100,
        )}% confidence. If that feels off, set it yourself — inference will never overwrite your choice.`,
      }),
    );
  } else {
    stateSection.appendChild(
      el("p", {
        class: "detail-note",
        text: thought.state_updated_at
          ? `You set this state on ${formatDateTime(thought.state_updated_at)}. Inference won't overwrite it.`
          : "You set this state yourself. Inference won't overwrite it.",
      }),
    );
  }

  const overrideGroup = el("div", {
    class: "state-override",
    role: "group",
    "aria-label": "Set state yourself",
  });
  const inlineStatus = el("p", {
    class: "inline-status",
    role: "status",
    "aria-live": "polite",
  });
  let busy = false;
  const overrideButtons = [];
  async function chooseState(nextState) {
    if (busy) return;
    busy = true;
    overrideGroup.setAttribute("aria-busy", "true");
    for (const button of overrideButtons) button.disabled = true;
    inlineStatus.classList.remove("is-error");
    inlineStatus.textContent = "";
    try {
      await actions.setState(thought.id, nextState);
    } catch (error) {
      busy = false;
      inlineStatus.classList.add("is-error");
      inlineStatus.textContent = error.message || "Could not update the state.";
      for (const button of overrideButtons) {
        button.disabled = button.dataset.current === "true";
      }
    } finally {
      overrideGroup.setAttribute("aria-busy", "false");
    }
  }
  for (const state of STATE_ORDER) {
    const stateMeta = STATE_META[state];
    const isCurrent = thought.state === state;
    const button = el(
      "button",
      {
        type: "button",
        class: `state-choice state-choice--${state}${isCurrent ? " is-current" : ""}`,
        style: { "--state-color": stateMeta.color },
        "aria-pressed": isCurrent ? "true" : "false",
        dataset: { current: isCurrent ? "true" : "false", state },
        disabled: isCurrent,
        title: isCurrent ? `Currently ${stateMeta.label}` : `Set state to ${stateMeta.label}`,
        onclick: () => chooseState(state),
      },
      el("span", {
        class: "state-choice-dot",
        style: { background: stateMeta.color },
        "aria-hidden": "true",
      }),
      el("span", { text: stateMeta.label }),
    );
    overrideButtons.push(button);
    overrideGroup.appendChild(button);
  }
  stateSection.appendChild(overrideGroup);
  stateSection.appendChild(inlineStatus);
  body.appendChild(stateSection);

  const temperatureSection = el("section", { class: "inspector-section" });
  temperatureSection.appendChild(detailLabel("Temperature"));
  if (thought.temperature !== null && thought.temperature !== undefined) {
    const band = BAND_META[temperatureBand(thought.temperature)];
    temperatureSection.appendChild(
      el(
        "p",
        { class: "temp-read-row" },
        el("span", {
          class: "temp-read-dot",
          style: { background: band.color },
          "aria-hidden": "true",
        }),
        el("span", {
          text: `${thought.temperature} / 5 · ${temperatureWord(thought.temperature)} — self-reported.`,
        }),
      ),
    );
  } else {
    temperatureSection.appendChild(
      el("p", {
        class: "detail-note",
        text: "Not set. The Temperature lens estimates it from state and language, and marks it as inferred.",
      }),
    );
  }
  body.appendChild(temperatureSection);

  const linksSection = el("section", { class: "inspector-section" });
  linksSection.appendChild(detailLabel("Links touching this thought"));
  const related = edges
    .filter(
      (edge) =>
        edge.status !== "rejected" &&
        (edge.from_thought_id === thought.id || edge.to_thought_id === thought.id),
    )
    .sort((first, second) => {
      if (first.status === second.status) return 0;
      return first.status === "suggested" ? -1 : 1;
    });
  if (related.length === 0) {
    linksSection.appendChild(
      el("p", {
        class: "detail-note",
        text: "Nothing has echoed, pulled, rubbed, or steadied around this thought yet.",
      }),
    );
  } else {
    const list = el("div", { class: "link-list" });
    for (const edge of related) {
      const edgeMeta = EDGE_META[edge.kind] || EDGE_META.echoes;
      const otherId =
        edge.from_thought_id === thought.id ? edge.to_thought_id : edge.from_thought_id;
      const other = thoughtsById.get(otherId);
      list.appendChild(
        el(
          "button",
          {
            type: "button",
            class: "link-row",
            style: { "--edge-color": edgeMeta.color },
            onclick: () => actions.openEdge(edge.id),
          },
          el("span", {
            class: "link-row-glyph",
            "aria-hidden": "true",
            text: edgeMeta.glyph,
          }),
          el(
            "span",
            { class: "link-row-main" },
            el(
              "span",
              { class: "link-row-title" },
              el("span", { text: relationLabel(edge, thought.id) }),
              el("span", {
                class: `status-chip status-chip--${edge.status}`,
                text: edge.status === "suggested" ? "Suggested" : "Accepted",
              }),
            ),
            el("span", {
              class: "link-row-snippet",
              text: other ? snippet(other.content, 72) : "Other thought",
            }),
          ),
          el("span", { class: "row-chevron", "aria-hidden": "true", text: "›" }),
        ),
      );
    }
    linksSection.appendChild(list);
  }
  body.appendChild(linksSection);

  body.appendChild(
    el("p", {
      class: "inspector-footnote",
      text: "Suggestions are never applied on their own. Open a suggested link to accept or dismiss it.",
    }),
  );
}

export function renderEdgeView(body, { edge, thoughtsById, actions }) {
  body.replaceChildren();
  const meta = EDGE_META[edge.kind] || EDGE_META.echoes;
  const statusLabel =
    edge.status === "suggested"
      ? "Suggested"
      : edge.status === "accepted"
        ? "Accepted"
        : "Dismissed";

  body.appendChild(
    el(
      "div",
      { class: "edge-hero", style: { "--edge-color": meta.color } },
      el("span", {
        class: "edge-glyph",
        "aria-hidden": "true",
        text: meta.glyph,
      }),
      el(
        "div",
        { class: "edge-hero-copy" },
        el("h3", {
          class: "inspector-title inspector-title--edge",
          id: "inspector-title",
          text: meta.label,
        }),
        el("p", { class: "edge-blurb", text: meta.blurb }),
      ),
    ),
  );

  body.appendChild(
    el(
      "div",
      { class: "edge-status-row" },
      el("span", {
        class: `status-chip status-chip--${edge.status}`,
        text: statusLabel,
      }),
      edge.decided_at
        ? el("span", {
            class: "edge-decided-at",
            text: `decided ${formatDateTime(edge.decided_at)}`,
          })
        : null,
    ),
  );

  const statusNote =
    edge.status === "suggested"
      ? "Suggestion only. Nothing changes in the lenses until you accept or dismiss it."
      : edge.status === "accepted"
        ? "You accepted this link. It now draws as a quiet solid line in the lenses."
        : "You dismissed this link. It stays out of the lenses, and inference won't bring it back.";
  body.appendChild(el("p", { class: "edge-note", text: statusNote }));

  if (edge.status === "suggested") {
    const actionRow = el("div", { class: "edge-actions" });
    const statusLine = el("p", {
      class: "inline-status",
      role: "status",
      "aria-live": "polite",
    });
    let busy = false;
    const acceptButton = el(
      "button",
      { type: "button", class: "btn-primary", onclick: () => decide("accepted") },
      "Accept link",
    );
    const dismissButton = el(
      "button",
      { type: "button", class: "btn-secondary", onclick: () => decide("rejected") },
      "Dismiss",
    );
    async function decide(decision) {
      if (busy) return;
      busy = true;
      acceptButton.disabled = true;
      dismissButton.disabled = true;
      acceptButton.textContent = decision === "accepted" ? "Accepting…" : "Accept link";
      dismissButton.textContent = decision === "rejected" ? "Dismissing…" : "Dismiss";
      statusLine.classList.remove("is-error");
      statusLine.textContent =
        decision === "accepted" ? "Saving accepted link…" : "Dismissing suggestion…";
      try {
        if (decision === "accepted") await actions.acceptEdge(edge.id);
        else await actions.rejectEdge(edge.id);
      } catch (error) {
        busy = false;
        acceptButton.disabled = false;
        dismissButton.disabled = false;
        acceptButton.textContent = "Accept link";
        dismissButton.textContent = "Dismiss";
        statusLine.classList.add("is-error");
        statusLine.textContent = error.message || "Could not save that decision.";
      }
    }
    actionRow.append(acceptButton, dismissButton);
    body.appendChild(actionRow);
    body.appendChild(statusLine);
  }

  const reasonSection = el("section", { class: "inspector-section" });
  reasonSection.appendChild(detailLabel("Why the lens suggested this"));
  reasonSection.appendChild(el("p", { class: "edge-reason", text: edge.reason }));
  body.appendChild(reasonSection);

  const betweenSection = el("section", { class: "inspector-section" });
  betweenSection.appendChild(detailLabel("Between these thoughts"));
  const [fromRole, toRole] = edgeRoles(edge.kind);
  const fromThought = thoughtsById.get(edge.from_thought_id);
  const toThought = thoughtsById.get(edge.to_thought_id);
  const between = el("div", { class: "edge-thoughts" });
  if (fromThought) {
    between.appendChild(
      thoughtCard(fromThought, { onOpen: actions.openThought, caption: fromRole }),
    );
  }
  between.appendChild(
    el("span", { class: "edge-arrow", "aria-hidden": "true", text: "↓" }),
  );
  if (toThought) {
    between.appendChild(thoughtCard(toThought, { onOpen: actions.openThought, caption: toRole }));
  }
  betweenSection.appendChild(between);
  body.appendChild(betweenSection);

  const provenance = el("section", { class: "inspector-section" });
  provenance.appendChild(detailLabel("Provenance"));
  const pct = Math.round(Number(edge.confidence) * 100);
  provenance.appendChild(
    el(
      "div",
      { class: "confidence-row" },
      el("span", { text: "Confidence" }),
      el("strong", { text: `${pct}%` }),
    ),
  );
  provenance.appendChild(
    el(
      "div",
      {
        class: "confidence-bar",
        role: "img",
        "aria-label": `Confidence ${pct}%`,
      },
      el("span", {
        class: "confidence-fill",
        style: { width: `${pct}%`, background: meta.color },
      }),
    ),
  );
  provenance.appendChild(
    el(
      "p",
      { class: "provenance-line" },
      "Method ",
      el("code", { text: edge.method }),
      " · version ",
      el("code", { text: edge.inference_version }),
    ),
  );
  const sharedTerms = Array.isArray(edge.evidence?.shared_terms)
    ? edge.evidence.shared_terms
    : [];
  if (sharedTerms.length > 0 || edge.evidence?.similarity !== undefined) {
    const evidence = el("div", { class: "evidence-row" });
    if (edge.evidence?.similarity !== undefined) {
      evidence.appendChild(
        el("span", {
          class: "evidence-chip",
          text: `word overlap ${Math.round(Number(edge.evidence.similarity) * 100)}%`,
        }),
      );
    }
    for (const term of sharedTerms.slice(0, 5)) {
      evidence.appendChild(
        el("span", { class: "evidence-chip evidence-chip--term", text: term }),
      );
    }
    provenance.appendChild(evidence);
  }
  provenance.appendChild(
    el("p", {
      class: "provenance-foot",
      text: `Suggested ${formatDateTime(edge.created_at)}${edge.decided_at ? ` · decided ${formatDateTime(edge.decided_at)}` : ""}.`,
    }),
  );
  body.appendChild(provenance);
}

export function renderClusterView(body, { cluster, thoughtsById, actions }) {
  body.replaceChildren();
  const ids = cluster.thought_ids || [];
  const members = ids
    .map((id) => thoughtsById.get(id))
    .filter(Boolean)
    .sort((first, second) => new Date(second.created_at) - new Date(first.created_at));
  const size = cluster.size ?? ids.length;

  body.appendChild(
    el("h3", {
      class: "inspector-title",
      id: "inspector-title",
      text: cluster.label || "Cluster",
    }),
  );

  const chips = el("div", { class: "cluster-meta-row" });
  chips.appendChild(
    el("span", {
      class: "meta-chip",
      text: `${size} ${pluralize(size, "thought")}`,
    }),
  );
  if (cluster.dominant_state && STATE_META[cluster.dominant_state]) {
    chips.appendChild(statePill(cluster.dominant_state));
  }
  if (cluster.recency !== null && cluster.recency !== undefined) {
    chips.appendChild(
      el("span", {
        class: "meta-chip",
        text: `recency ${Math.round(Number(cluster.recency) * 100)}%`,
      }),
    );
  }
  if (cluster.avg_temperature !== null && cluster.avg_temperature !== undefined) {
    chips.appendChild(
      el("span", {
        class: "meta-chip",
        text: `avg temperature ${formatTemperature(cluster.avg_temperature)} / 5`,
      }),
    );
  }
  body.appendChild(chips);

  body.appendChild(
    el("p", {
      class: "detail-note",
      text: "Derived on the fly from shared words across the last 30 days — not pinned or renamed by you yet.",
    }),
  );

  body.appendChild(
    el("p", { class: "detail-label spaced", text: "Thoughts in this cluster" }),
  );
  const list = el("div", { class: "mini-thought-list" });
  if (members.length === 0) {
    list.appendChild(
      el("p", { class: "detail-note", text: "No thoughts are available in this window." }),
    );
  }
  for (const thought of members) {
    list.appendChild(thoughtCard(thought, { onOpen: actions.openThought }));
  }
  body.appendChild(list);
}

export function renderListView(body, { title, note, thoughtIds, thoughtsById, actions }) {
  body.replaceChildren();
  const members = (thoughtIds || [])
    .map((id) => thoughtsById.get(id))
    .filter(Boolean)
    .sort((first, second) => new Date(second.created_at) - new Date(first.created_at));

  body.appendChild(
    el("h3", { class: "inspector-title", id: "inspector-title", text: title }),
  );
  if (note) body.appendChild(el("p", { class: "detail-note", text: note }));

  body.appendChild(
    el("p", {
      class: "detail-label spaced",
      text: `${members.length} ${pluralize(members.length, "thought")}`,
    }),
  );
  const list = el("div", { class: "mini-thought-list" });
  if (members.length === 0) {
    list.appendChild(
      el("p", { class: "detail-note", text: "Nothing is resting here right now." }),
    );
  }
  for (const thought of members) {
    list.appendChild(thoughtCard(thought, { onOpen: actions.openThought }));
  }
  body.appendChild(list);
}
