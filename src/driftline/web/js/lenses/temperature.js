import { el, svg } from "../dom.js";
import {
  BAND_META,
  formatDay,
  formatTemperature,
  pluralize,
  snippet,
} from "../format.js";
import { emptyState, legendItem } from "../lens-ui.js";

const VIEW_WIDTH = 1000;
const VIEW_HEIGHT = 420;
const PLOT_LEFT = 74;
const PLOT_RIGHT = VIEW_WIDTH - 92;
const PLOT_TOP = 28;
const PLOT_BOTTOM = VIEW_HEIGHT - 46;

function activateOnKeyboard(event, action) {
  if (event.key === "Enter" || event.key === " ") {
    event.preventDefault();
    action();
  }
}

function buildCard({ tone, title, subtitle, items, emptyText, dominant, openCluster }) {
  const card = el("section", {
    class: `temp-card temp-card--${tone}`,
    "aria-label": title,
  });
  card.appendChild(
    el(
      "header",
      { class: "temp-card-head" },
      el("span", {
        class: `temp-card-orb temp-card-orb--${tone}`,
        "aria-hidden": "true",
      }),
      el(
        "div",
        null,
        el("h4", { class: "temp-card-title", text: title }),
        el("p", { class: "temp-card-sub", text: subtitle }),
      ),
    ),
  );
  if (!items.length) {
    card.appendChild(el("p", { class: "temp-card-empty", text: emptyText }));
    return card;
  }
  const list = el("div", { class: "temp-card-list" });
  for (const item of items) {
    const metaText =
      tone === "anchors"
        ? `${item.anchor_count} ${pluralize(item.anchor_count, "anchor")} · ${item.size} ${pluralize(item.size, "thought")} · avg ${formatTemperature(item.avg_temperature)} / 5`
        : `${item.tension_count} ${pluralize(item.tension_count, "tension")} · ${item.size} ${pluralize(item.size, "thought")} · avg ${formatTemperature(item.avg_temperature)} / 5 · still open`;
    const clusterPayload = {
      id: item.id,
      label: item.label,
      thought_ids: item.thought_ids,
      size: item.size,
      dominant_state: dominant,
      terms: String(item.label).split(" · "),
      avg_temperature: item.avg_temperature,
    };
    list.appendChild(
      el(
        "button",
        {
          type: "button",
          class: "temp-cluster-row",
          onclick: () => openCluster(clusterPayload),
        },
        el(
          "span",
          { class: "temp-cluster-main" },
          el("span", { class: "temp-cluster-label", text: item.label }),
          el("span", { class: "temp-cluster-meta", text: metaText }),
        ),
        el("span", { class: "row-chevron", "aria-hidden": "true", text: "›" }),
      ),
    );
  }
  card.appendChild(list);
  return card;
}

export function mountTemperature(container, ctx) {
  const { data, thoughtsById, actions } = ctx;
  const root = el("div", { class: "lens-view lens-temperature" });
  const points = data.points || [];

  if (points.length === 0) {
    root.appendChild(
      emptyState(
        "No temperature to read yet",
        "Capture a thought — optionally with a temperature from 1 to 5 — and its warmth will begin to show here.",
      ),
    );
    container.appendChild(root);
    return undefined;
  }

  const windowDays = data.window_days || 30;
  const plotWidth = PLOT_RIGHT - PLOT_LEFT;
  const plotHeight = PLOT_BOTTOM - PLOT_TOP;
  const xFor = (day) =>
    PLOT_LEFT + (Math.max(0, Math.min(windowDays, day)) / windowDays) * plotWidth;
  const yFor = (value) =>
    PLOT_TOP + ((5 - Math.max(1, Math.min(5, value))) / 4) * plotHeight;

  const chart = svg("svg", {
    viewBox: `0 0 ${VIEW_WIDTH} ${VIEW_HEIGHT}`,
    class: "temperature-svg",
    role: "group",
    "aria-label": `Thirty day temperature chart with ${points.length} ${pluralize(points.length, "thought")}.`,
  });

  const bands = [
    { key: "calm", low: 3.5, high: 5, opacity: 0.075 },
    { key: "neutral", low: 2.5, high: 3.5, opacity: 0.045 },
    { key: "tense", low: 1, high: 2.5, opacity: 0.06 },
  ];
  const bandsLayer = svg("g", { class: "temp-bands" });
  for (const band of bands) {
    const meta = BAND_META[band.key];
    const top = yFor(band.high);
    const bottom = yFor(band.low);
    bandsLayer.appendChild(
      svg("rect", {
        x: PLOT_LEFT,
        y: top.toFixed(1),
        width: plotWidth,
        height: (bottom - top).toFixed(1),
        fill: meta.color,
        "fill-opacity": band.opacity,
      }),
    );
    bandsLayer.appendChild(
      svg("text", {
        x: PLOT_RIGHT + 12,
        y: ((top + bottom) / 2 + 3).toFixed(1),
        "text-anchor": "start",
        class: "temp-band-label",
        fill: meta.color,
        text: meta.label.toLowerCase(),
      }),
    );
  }
  chart.appendChild(bandsLayer);

  const gridLayer = svg("g", { class: "temp-grid" });
  for (const value of [1, 2, 3, 4, 5]) {
    const y = yFor(value);
    gridLayer.appendChild(
      svg("line", {
        x1: PLOT_LEFT,
        y1: y.toFixed(1),
        x2: PLOT_RIGHT,
        y2: y.toFixed(1),
        class: "temp-gridline",
      }),
    );
    gridLayer.appendChild(
      svg("text", {
        x: PLOT_LEFT - 14,
        y: (y + 4).toFixed(1),
        "text-anchor": "end",
        class: "temp-axis-label",
        text: String(value),
      }),
    );
  }
  for (const boundary of [2.5, 3.5]) {
    const y = yFor(boundary);
    gridLayer.appendChild(
      svg("line", {
        x1: PLOT_LEFT,
        y1: y.toFixed(1),
        x2: PLOT_RIGHT,
        y2: y.toFixed(1),
        class: "temp-boundary",
      }),
    );
  }
  chart.appendChild(gridLayer);

  const tickDays = [0, windowDays / 3, (windowDays * 2) / 3, windowDays];
  const axisLayer = svg("g", { class: "temp-time-axis" });
  tickDays.forEach((day, index) => {
    const x = xFor(day);
    const label =
      index === tickDays.length - 1 ? "today" : `${Math.round(windowDays - day)}d ago`;
    const anchor =
      index === 0 ? "start" : index === tickDays.length - 1 ? "end" : "middle";
    axisLayer.appendChild(
      svg("line", {
        x1: x.toFixed(1),
        y1: PLOT_TOP,
        x2: x.toFixed(1),
        y2: PLOT_BOTTOM,
        class: "temp-time-line",
      }),
    );
    axisLayer.appendChild(
      svg("text", {
        x: x.toFixed(1),
        y: VIEW_HEIGHT - 16,
        "text-anchor": anchor,
        class: "temp-axis-label",
        text: label,
      }),
    );
  });
  chart.appendChild(axisLayer);

  const dayTotals = new Map();
  for (const point of points) {
    const bucket = dayTotals.get(point.date) || { total: 0, count: 0 };
    bucket.total += point.day;
    bucket.count += 1;
    dayTotals.set(point.date, bucket);
  }
  const dailyPoints = (data.daily || [])
    .map((entry) => {
      const bucket = dayTotals.get(entry.date);
      if (!bucket) return null;
      return { day: bucket.total / bucket.count, value: entry.avg_temperature };
    })
    .filter(Boolean)
    .sort((first, second) => first.day - second.day);

  if (dailyPoints.length > 1) {
    const path = dailyPoints
      .map((entry, index) => {
        const command = index === 0 ? "M" : "L";
        return `${command} ${xFor(entry.day).toFixed(1)} ${yFor(entry.value).toFixed(1)}`;
      })
      .join(" ");
    chart.appendChild(
      svg("path", { d: path, class: "temp-daily-line", fill: "none" }),
    );
  }

  const pointsLayer = svg("g", { class: "temp-points" });
  const ordered = [...points].sort(
    (first, second) => first.day - second.day || first.thought_id.localeCompare(second.thought_id),
  );
  for (const point of ordered) {
    const bandMeta = BAND_META[point.band] || BAND_META.neutral;
    const color = bandMeta.color;
    const thought = thoughtsById.get(point.thought_id);
    const isUser = point.source === "user";
    const x = xFor(point.day);
    const y = yFor(point.value);
    const valueText = formatTemperature(point.value);
    const bandWord = bandMeta.label.toLowerCase();
    const sourceWord = isUser ? "self-reported" : "inferred";
    const group = svg("g", {
      class: `temp-point temp-point--${point.source}`,
      tabindex: "0",
      role: "button",
      "aria-label": `${formatDay(point.date)}: temperature ${valueText} of 5, ${bandWord}, ${sourceWord}. Open thought.`,
      onclick: () => actions.openThought(point.thought_id),
      onkeydown: (event) => activateOnKeyboard(event, () => actions.openThought(point.thought_id)),
    });
    group.appendChild(
      svg("title", {
        text: `${formatDay(point.date)} · ${valueText} / 5 · ${bandWord} · ${sourceWord}${thought ? ` — ${snippet(thought.content, 90)}` : ""}`,
      }),
    );
    group.appendChild(
      svg("circle", {
        cx: x.toFixed(1),
        cy: y.toFixed(1),
        r: (16 + (point.value - 1) * 2.6).toFixed(1),
        fill: color,
        opacity: isUser ? 0.36 : 0.17,
        class: "temp-glow",
        style: { filter: `blur(${isUser ? 11 : 9}px)` },
      }),
    );
    if (isUser) {
      group.appendChild(
        svg("circle", {
          cx: x.toFixed(1),
          cy: y.toFixed(1),
          r: 6,
          fill: color,
          stroke: "#080d19",
          "stroke-width": 1.6,
          class: "temp-core",
        }),
      );
    } else {
      group.appendChild(
        svg("circle", {
          cx: x.toFixed(1),
          cy: y.toFixed(1),
          r: 5.4,
          fill: "#0b1222",
          stroke: color,
          "stroke-width": 2,
          class: "temp-core",
        }),
      );
    }
    group.appendChild(
      svg("circle", {
        cx: x.toFixed(1),
        cy: y.toFixed(1),
        r: 17,
        fill: "transparent",
        class: "temp-point-hit",
      }),
    );
    pointsLayer.appendChild(group);
  }
  chart.appendChild(pointsLayer);

  root.appendChild(el("div", { class: "lens-scroll temp-chart-wrap" }, chart));

  const userCount = points.filter((point) => point.source === "user").length;
  const inferredCount = points.length - userCount;
  const legend = el("div", { class: "lens-legend temp-legend" });
  for (const key of ["tense", "neutral", "calm"]) {
    legend.appendChild(legendItem(BAND_META[key].color, BAND_META[key].label));
  }
  legend.appendChild(el("span", { class: "legend-sep", "aria-hidden": "true" }));
  legend.appendChild(
    el(
      "span",
      { class: "legend-item" },
      el("span", { class: "legend-marker", style: { background: "#dfe7f7" }, "aria-hidden": "true" }),
      "self-reported",
    ),
  );
  legend.appendChild(
    el(
      "span",
      { class: "legend-item" },
      el("span", { class: "legend-marker legend-marker--ring", "aria-hidden": "true" }),
      "inferred",
    ),
  );
  const footer = el("div", { class: "lens-footer lens-footer--temperature" }, legend);
  footer.appendChild(
    el("span", {
      class: "count-note",
      text: `${userCount} self-reported · ${inferredCount} inferred`,
    }),
  );
  root.appendChild(footer);

  const cards = el("div", { class: "temp-cards" });
  cards.appendChild(
    buildCard({
      tone: "anchors",
      title: "Anchor reflections",
      subtitle: "Steady clusters that keep offering shelter.",
      items: data.anchors || [],
      emptyText: "No anchor has gathered into a cluster yet. A grounded thought plus an echo is enough to start one.",
      dominant: "anchor",
      openCluster: actions.openCluster,
    }),
  );
  cards.appendChild(
    buildCard({
      tone: "fog",
      title: "Fog loops",
      subtitle: "Recurring tension that hasn't found a decision yet.",
      items: data.fog_loops || [],
      emptyText: "No fog loops in this window. Tension isn't circling the same theme without an exit.",
      dominant: "tension",
      openCluster: actions.openCluster,
    }),
  );
  root.appendChild(cards);

  container.appendChild(root);
  return undefined;
}
