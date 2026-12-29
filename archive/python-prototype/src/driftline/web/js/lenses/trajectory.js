import { el, svg } from "../dom.js";
import {
  EDGE_META,
  STATE_META,
  STATE_ORDER,
  formatDay,
  pluralize,
  snippet,
  truncate,
} from "../format.js";
import { emptyState, legendItem } from "../lens-ui.js";

const VIEW_WIDTH = 1000;
const MARGIN_LEFT = 150;
const MARGIN_RIGHT = 44;
const AXIS_TOP = 60;
const LANE_HEIGHT = 62;
const BOTTOM_PAD = 42;

function smoothPath(points) {
  if (points.length === 0) return "";
  if (points.length === 1) {
    const only = points[0];
    return `M ${(only.x - 26).toFixed(1)} ${only.y.toFixed(1)} L ${(only.x + 26).toFixed(1)} ${only.y.toFixed(1)}`;
  }
  let path = `M ${points[0].x.toFixed(1)} ${points[0].y.toFixed(1)}`;
  for (let index = 0; index < points.length - 1; index += 1) {
    const p0 = points[index - 1] || points[index];
    const p1 = points[index];
    const p2 = points[index + 1];
    const p3 = points[index + 2] || p2;
    const c1x = p1.x + (p2.x - p0.x) / 6;
    const c1y = p1.y + (p2.y - p0.y) / 6;
    const c2x = p2.x - (p3.x - p1.x) / 6;
    const c2y = p2.y - (p3.y - p1.y) / 6;
    path += ` C ${c1x.toFixed(1)} ${c1y.toFixed(1)}, ${c2x.toFixed(1)} ${c2y.toFixed(1)}, ${p2.x.toFixed(1)} ${p2.y.toFixed(1)}`;
  }
  return path;
}

function arcPath(from, to) {
  const midX = (from.x + to.x) / 2;
  const midY = Math.min(from.y, to.y) - 32;
  const dx = to.x - from.x;
  const cx = Math.abs(dx) < 34 ? midX + 30 : midX;
  const cy = Math.abs(dx) < 34 ? midY - 6 : midY;
  return `M ${from.x.toFixed(1)} ${from.y.toFixed(1)} Q ${cx.toFixed(1)} ${cy.toFixed(1)}, ${to.x.toFixed(1)} ${to.y.toFixed(1)}`;
}

function flowPath(from, to) {
  const dx = to.x - from.x;
  const bend = Math.max(46, Math.abs(dx) * 0.4);
  const direction = dx >= 0 ? 1 : -1;
  const c1x = from.x + direction * bend;
  const c2x = to.x - direction * bend;
  return `M ${from.x.toFixed(1)} ${from.y.toFixed(1)} C ${c1x.toFixed(1)} ${from.y.toFixed(1)}, ${c2x.toFixed(1)} ${to.y.toFixed(1)}, ${to.x.toFixed(1)} ${to.y.toFixed(1)}`;
}

function diamondPoints(x, y, radius) {
  return [
    `${x.toFixed(1)},${(y - radius).toFixed(1)}`,
    `${(x + radius).toFixed(1)},${y.toFixed(1)}`,
    `${x.toFixed(1)},${(y + radius).toFixed(1)}`,
    `${(x - radius).toFixed(1)},${y.toFixed(1)}`,
  ].join(" ");
}

function activateOnKeyboard(event, action) {
  if (event.key === "Enter" || event.key === " ") {
    event.preventDefault();
    action();
  }
}

function dominantState(points) {
  const counts = {};
  for (const point of points) {
    counts[point.state] = (counts[point.state] || 0) + 1;
  }
  let winner = "spark";
  let best = -1;
  for (const state of ["tension", "decision", "anchor", "spark"]) {
    const count = counts[state] || 0;
    if (count > best) {
      best = count;
      winner = state;
    }
  }
  return winner;
}

export function mountTrajectory(container, ctx) {
  const { data, thoughtsById, actions } = ctx;
  const root = el("div", { class: "lens-view lens-trajectory" });
  const lanes = data.threads || [];

  if (!data.total_thoughts || lanes.length === 0) {
    root.appendChild(
      emptyState(
        "No trajectory yet",
        "Every captured thought is a point in time. Once a few exist, their threads and turns will draw themselves here from left to right.",
      ),
    );
    container.appendChild(root);
    return undefined;
  }

  const windowDays = data.window_days || 30;
  const viewHeight = AXIS_TOP + lanes.length * LANE_HEIGHT + BOTTOM_PAD;
  const plotWidth = VIEW_WIDTH - MARGIN_LEFT - MARGIN_RIGHT;
  const xFor = (day) =>
    MARGIN_LEFT + (Math.max(0, Math.min(windowDays, day)) / windowDays) * plotWidth;
  const laneY = (index) => AXIS_TOP + index * LANE_HEIGHT + LANE_HEIGHT / 2;

  const chart = svg("svg", {
    viewBox: `0 0 ${VIEW_WIDTH} ${viewHeight}`,
    class: "trajectory-svg",
    role: "group",
    "aria-label": `Thirty day trajectory with ${lanes.length} ${pluralize(lanes.length, "thread")} and ${data.decisions.length} ${pluralize(data.decisions.length, "decision")}.`,
  });

  const axisLayer = svg("g", { class: "traj-axis" });
  const tickDays = [0, windowDays / 3, (windowDays * 2) / 3, windowDays];
  tickDays.forEach((day, index) => {
    const x = xFor(day);
    const label = index === tickDays.length - 1 ? "now" : `${Math.round(windowDays - day)}d ago`;
    const anchor = index === 0 ? "start" : index === tickDays.length - 1 ? "end" : "middle";
    axisLayer.appendChild(
      svg("line", {
        x1: x.toFixed(1),
        y1: AXIS_TOP - 24,
        x2: x.toFixed(1),
        y2: viewHeight - BOTTOM_PAD + 8,
        class: "traj-gridline",
      }),
    );
    axisLayer.appendChild(
      svg("text", {
        x: x.toFixed(1),
        y: 26,
        "text-anchor": anchor,
        class: "traj-axis-label",
        text: label,
      }),
    );
  });
  chart.appendChild(axisLayer);

  const lanesLayer = svg("g", { class: "traj-lanes" });
  const edgesLayer = svg("g", { class: "traj-edges" });
  const pointsLayer = svg("g", { class: "traj-points" });
  const positions = new Map();
  const laneCoords = [];

  lanes.forEach((thread, laneIndex) => {
    const centerY = laneY(laneIndex);
    const sortedPoints = [...thread.points].sort(
      (first, second) =>
        first.day - second.day || first.thought_id.localeCompare(second.thought_id),
    );
    let previousX = Number.NEGATIVE_INFINITY;
    let alternate = 0;
    const coords = sortedPoints.map((point) => {
      const x = xFor(point.day);
      let offset = 0;
      if (Math.abs(x - previousX) < 16) {
        alternate = alternate <= 0 ? 1 : -1;
        offset = alternate * 9;
      } else {
        alternate = 0;
      }
      previousX = x;
      const coord = { ...point, x, y: centerY + offset, threadId: thread.id };
      positions.set(point.thought_id, coord);
      return coord;
    });
    laneCoords.push({ thread, centerY, coords });

    const isDrifting = thread.id === "drifting";
    const riverColor = isDrifting
      ? "#9fb4ff"
      : STATE_META[dominantState(thread.points)].color;
    const laneGroup = svg("g", { class: "traj-lane" });
    laneGroup.appendChild(
      svg("path", {
        d: smoothPath(coords),
        class: `traj-river ${isDrifting ? "traj-river--drift" : ""}`.trim(),
        stroke: riverColor,
      }),
    );
    laneGroup.appendChild(
      svg("title", {
        text: `${thread.label}: ${thread.points.length} ${pluralize(thread.points.length, "thought")}`,
      }),
    );
    laneGroup.appendChild(
      svg("text", {
        x: 14,
        y: centerY - 2,
        class: "traj-lane-name",
        text: truncate(thread.label, 19),
      }),
    );
    laneGroup.appendChild(
      svg("text", {
        x: 14,
        y: centerY + 13,
        class: "traj-lane-meta",
        text: `${thread.points.length} ${pluralize(thread.points.length, "thought")}`,
      }),
    );
    lanesLayer.appendChild(laneGroup);
  });

  chart.appendChild(lanesLayer);

  for (const edge of data.edges || []) {
    const from = positions.get(edge.from_thought_id);
    const to = positions.get(edge.to_thought_id);
    if (!from || !to) continue;
    const meta = EDGE_META[edge.kind] || EDGE_META.echoes;
    const isSuggested = edge.status === "suggested";
    const path = from.threadId === to.threadId ? arcPath(from, to) : flowPath(from, to);
    const group = svg("g", {
      class: `traj-edge-group traj-edge-group--${isSuggested ? "suggested" : "accepted"}`,
      tabindex: "0",
      role: "button",
      "aria-label": `${isSuggested ? "Suggested" : "Accepted"} ${meta.label} link. Open for details.`,
      onclick: () => actions.openEdge(edge.id),
      onkeydown: (event) => activateOnKeyboard(event, () => actions.openEdge(edge.id)),
    });
    group.appendChild(
      svg("title", {
        text: `${isSuggested ? "Suggested" : "Accepted"} · ${meta.label} · review in inspector`,
      }),
    );
    group.appendChild(
      svg("path", {
        d: path,
        fill: "none",
        stroke: meta.color,
        class: `traj-edge-visible traj-edge-visible--${isSuggested ? "suggested" : "accepted"}`,
      }),
    );
    group.appendChild(
      svg("path", {
        d: path,
        fill: "none",
        stroke: "transparent",
        "stroke-width": 15,
        class: "traj-edge-hit",
      }),
    );
    edgesLayer.appendChild(group);
  }
  chart.appendChild(edgesLayer);

  for (const { coords } of laneCoords) {
    for (const coord of coords) {
      const meta = STATE_META[coord.state] || STATE_META.spark;
      const thought = thoughtsById.get(coord.thought_id);
      const isDecision = coord.state === "decision";
      const isUser = coord.state_origin === "user";
      const x = coord.x;
      const y = coord.y;
      const group = svg("g", {
        class: `traj-point-group traj-point-group--${coord.state}`,
        tabindex: "0",
        role: "button",
        "aria-label": `${formatDay(coord.date)}: ${meta.label}. ${thought ? snippet(thought.content, 70) : ""} Open thought.`,
        onclick: () => actions.openThought(coord.thought_id),
        onkeydown: (event) => activateOnKeyboard(event, () => actions.openThought(coord.thought_id)),
      });
      const titleBits = [
        meta.label,
        formatDay(coord.date),
        isUser ? "set by you" : "inferred",
      ];
      if (coord.temperature !== null && coord.temperature !== undefined) {
        titleBits.push(`temperature ${coord.temperature}/5`);
      }
      group.appendChild(
        svg("title", {
          text: `${titleBits.join(" · ")}${thought ? ` — ${snippet(thought.content, 90)}` : ""}`,
        }),
      );
      group.appendChild(
        svg("circle", {
          cx: x.toFixed(1),
          cy: y.toFixed(1),
          r: isDecision ? 17 : 11.5,
          fill: meta.color,
          opacity: 0.15,
          class: "traj-point-halo",
        }),
      );
      if (isDecision) {
        group.appendChild(
          svg("circle", {
            cx: x.toFixed(1),
            cy: y.toFixed(1),
            r: 11.5,
            fill: "none",
            stroke: meta.color,
            "stroke-opacity": 0.42,
            "stroke-width": 1.2,
          }),
        );
        group.appendChild(
          svg("polygon", {
            points: diamondPoints(x, y, 7.4),
            fill: meta.color,
            stroke: "#080d19",
            "stroke-width": 1.8,
            class: "traj-point",
          }),
        );
      } else {
        group.appendChild(
          svg("circle", {
            cx: x.toFixed(1),
            cy: y.toFixed(1),
            r: 6.6,
            fill: meta.color,
            stroke: "#080d19",
            "stroke-width": 1.8,
            class: "traj-point",
          }),
        );
      }
      if (isUser) {
        group.appendChild(
          svg("circle", {
            cx: x.toFixed(1),
            cy: y.toFixed(1),
            r: isDecision ? 12.6 : 10.6,
            fill: "none",
            stroke: "rgba(244,247,255,.72)",
            "stroke-width": 1,
            class: "traj-user-ring",
          }),
        );
      }
      group.appendChild(
        svg("circle", {
          cx: x.toFixed(1),
          cy: y.toFixed(1),
          r: 17,
          fill: "transparent",
          class: "traj-point-hit",
        }),
      );
      if (isDecision) {
        group.appendChild(
          svg("text", {
            x: x.toFixed(1),
            y: (y - 22).toFixed(1),
            "text-anchor": "middle",
            class: "traj-decision-tag",
            text: "decision",
          }),
        );
      }
      pointsLayer.appendChild(group);
    }
  }
  chart.appendChild(pointsLayer);

  const scroll = el("div", { class: "lens-scroll" }, chart);
  root.appendChild(scroll);

  const footer = el("div", { class: "lens-footer lens-footer--trajectory" });
  const legend = el("div", { class: "lens-legend" });
  for (const state of STATE_ORDER) {
    legend.appendChild(legendItem(STATE_META[state].color, STATE_META[state].label));
  }
  legend.appendChild(legendItem("#f4f7ff", "set by you", "ring"));
  footer.appendChild(legend);

  const suggestedEdges = (data.edges || []).filter((edge) => edge.status === "suggested");
  if (suggestedEdges.length > 0) {
    const suggestionRow = el(
      "div",
      { class: "traj-suggested" },
      el("span", { class: "traj-suggested-label", text: "Suggested links" }),
    );
    const chipRow = el("div", { class: "edge-chip-row" });
    for (const edge of suggestedEdges) {
      const meta = EDGE_META[edge.kind] || EDGE_META.echoes;
      chipRow.appendChild(
        el(
          "button",
          {
            type: "button",
            class: "edge-chip",
            style: { "--edge-color": meta.color },
            title: `${meta.label} — review suggestion in inspector`,
            onclick: () => actions.openEdge(edge.id),
          },
          el("span", { class: "edge-chip-glyph", "aria-hidden": "true", text: meta.glyph }),
          meta.label,
        ),
      );
    }
    suggestionRow.appendChild(chipRow);
    footer.appendChild(suggestionRow);
  }

  footer.appendChild(
    el("span", {
      class: "count-note",
      text: `${data.threads.length} ${pluralize(data.threads.length, "thread")} · ${(data.edges || []).length} ${pluralize((data.edges || []).length, "link")} · ${data.decisions.length} ${pluralize(data.decisions.length, "decision")}`,
    }),
  );
  root.appendChild(footer);

  container.appendChild(root);
  return undefined;
}
