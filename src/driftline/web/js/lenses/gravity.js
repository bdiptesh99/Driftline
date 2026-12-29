import { el, svg } from "../dom.js";
import { STATE_META, STATE_ORDER, pluralize } from "../format.js";
import { emptyState, legendItem } from "../lens-ui.js";

const VIEW_WIDTH = 1000;
const VIEW_HEIGHT = 560;

function hashString(text) {
  let hash = 2166136261;
  for (let index = 0; index < text.length; index += 1) {
    hash ^= text.charCodeAt(index);
    hash = Math.imul(hash, 16777619);
  }
  return hash >>> 0;
}

function radiusFor(size) {
  return Math.round(Math.max(58, Math.min(128, 44 + 25 * Math.sqrt(Math.max(1, size)))));
}

function layoutClouds(clusters) {
  const count = clusters.length;
  const items = clusters.map((cluster, index) => {
    const seed = hashString(`${cluster.id}:${cluster.label}`);
    const angle = index * 2.399963229728653 + ((seed % 360) / 360) * 0.35;
    const ring = count === 1 ? 0 : 118 + 30 * (index % 3);
    return {
      ...cluster,
      r: radiusFor(cluster.size),
      x: count === 1 ? VIEW_WIDTH / 2 : VIEW_WIDTH / 2 + Math.cos(angle) * ring,
      y: count === 1 ? VIEW_HEIGHT / 2 : VIEW_HEIGHT / 2 + Math.sin(angle) * ring * 0.66,
    };
  });

  const padX = 24;
  const padY = 24;
  for (let iteration = 0; iteration < 190; iteration += 1) {
    for (let firstIndex = 0; firstIndex < items.length; firstIndex += 1) {
      for (let secondIndex = firstIndex + 1; secondIndex < items.length; secondIndex += 1) {
        const first = items[firstIndex];
        const second = items[secondIndex];
        let dx = second.x - first.x;
        let dy = second.y - first.y;
        let distance = Math.hypot(dx, dy);
        const minimum = first.r + second.r + 18;
        if (distance < minimum) {
          if (distance < 0.001) {
            dx = Math.cos(firstIndex + secondIndex + 1);
            dy = Math.sin(firstIndex + secondIndex + 1);
            distance = 1;
          }
          const push = (minimum - distance) / 2;
          const nx = dx / distance;
          const ny = dy / distance;
          first.x -= nx * push;
          first.y -= ny * push;
          second.x += nx * push;
          second.y += ny * push;
        }
      }
    }
    for (const item of items) {
      item.x += (VIEW_WIDTH / 2 - item.x) * 0.004;
      item.y += (VIEW_HEIGHT / 2 - item.y) * 0.004;
      item.x = Math.max(padX + item.r, Math.min(VIEW_WIDTH - padX - item.r, item.x));
      item.y = Math.max(padY + item.r, Math.min(VIEW_HEIGHT - padY - item.r, item.y));
    }
  }
  return items;
}

function splitLabel(label) {
  const parts = String(label || "Untitled")
    .split(" · ")
    .map((part) => part.trim())
    .filter(Boolean);
  if (parts.length === 0) return ["Untitled"];
  if (parts.length === 1) return parts;
  return [parts[0], parts.slice(1).join(" · ")];
}

function buildCloud(defs, cloud) {
  const stateMeta = STATE_META[cloud.dominant_state] || STATE_META.spark;
  const color = stateMeta.color;
  const brightness = Math.max(0, Math.min(1, Number(cloud.brightness ?? 0.6)));
  const glow = 0.52 + 0.48 * brightness;
  const seed = hashString(`${cloud.id}:${cloud.label}`);

  const gradientId = `gravity-glow-${cloud.id}`;
  defs.appendChild(
    svg(
      "radialGradient",
      { id: gradientId, cx: "50%", cy: "48%", r: "55%" },
      svg("stop", {
        offset: "0%",
        "stop-color": color,
        "stop-opacity": (0.68 * glow).toFixed(2),
      }),
      svg("stop", {
        offset: "46%",
        "stop-color": color,
        "stop-opacity": (0.32 * glow).toFixed(2),
      }),
      svg("stop", { offset: "100%", "stop-color": color, "stop-opacity": "0" }),
    ),
  );

  const group = svg("g", {
    class: "gravity-cloud",
    transform: `translate(${cloud.x.toFixed(1)} ${cloud.y.toFixed(1)})`,
    tabindex: "0",
    role: "button",
    "aria-label": `${cloud.label}: ${cloud.size} ${pluralize(cloud.size, "thought")}, mostly ${stateMeta.label}. Open cluster.`,
    onclick: () => cloud.onOpen(),
    onkeydown: (event) => {
      if (event.key === "Enter" || event.key === " ") {
        event.preventDefault();
        cloud.onOpen();
      }
    },
  });
  group.appendChild(
    svg("title", {
      text: `${cloud.label} · ${cloud.size} ${pluralize(cloud.size, "thought")} · mostly ${stateMeta.label}`,
    }),
  );

  const floater = svg("g", {
    class: "cloud-floater",
    style: {
      animationDuration: `${9 + (seed % 5)}s`,
      animationDelay: `-${seed % 7}s`,
    },
  });

  floater.appendChild(
    svg("circle", {
      r: (cloud.r * 1.58).toFixed(1),
      fill: `url(#${gradientId})`,
    }),
  );

  const puffs = [
    [-0.4, -0.22, 0.56],
    [0.36, -0.28, 0.5],
    [0.28, 0.32, 0.52],
    [-0.22, 0.4, 0.46],
  ];
  for (const [px, py, pr] of puffs) {
    floater.appendChild(
      svg("circle", {
        cx: (px * cloud.r).toFixed(1),
        cy: (py * cloud.r).toFixed(1),
        r: (pr * cloud.r).toFixed(1),
        fill: color,
        class: "cloud-puff",
        style: {
          opacity: (0.16 + 0.3 * brightness).toFixed(2),
          filter: `blur(${Math.round(cloud.r * 0.22)}px)`,
        },
      }),
    );
  }

  floater.appendChild(
    svg("circle", {
      r: (cloud.r * 0.9).toFixed(1),
      class: "cloud-ring",
    }),
  );

  const lines = splitLabel(cloud.label);
  const lineHeight = 21;
  const blockHeight = lines.length * lineHeight + 20;
  const firstLineY = -blockHeight / 2 + 14;
  const titleSize = cloud.r >= 108 ? 19 : 17;
  lines.forEach((line, index) => {
    floater.appendChild(
      svg("text", {
        class: "cloud-label",
        x: 0,
        y: (firstLineY + index * lineHeight).toFixed(1),
        "text-anchor": "middle",
        "font-size": titleSize,
        text: line,
      }),
    );
  });
  floater.appendChild(
    svg("text", {
      class: "cloud-meta",
      x: 0,
      y: (firstLineY + lines.length * lineHeight + 7).toFixed(1),
      "text-anchor": "middle",
      "font-size": 12,
      text: `${cloud.size} ${pluralize(cloud.size, "thought")}`,
    }),
  );

  group.appendChild(floater);
  return group;
}

export function mountGravity(container, ctx) {
  const { data, actions } = ctx;
  const root = el("div", { class: "lens-view lens-gravity" });

  if (!data.total_thoughts) {
    root.appendChild(
      emptyState(
        "The sky is still clear",
        "Capture a few thoughts and the themes that keep returning will gather here as soft clouds.",
      ),
    );
    container.appendChild(root);
    return undefined;
  }

  const clusters = data.clusters || [];
  if (clusters.length === 0) {
    root.appendChild(
      emptyState(
        "Nothing has recurred yet",
        "Themes appear here once at least two thoughts share enough language. Single thoughts rest quietly off the map until then.",
      ),
    );
  } else {
    const laidOut = layoutClouds(clusters).map((cloud) => ({
      ...cloud,
      onOpen: () => actions.openCluster(cloud),
    }));
    const canvas = svg("svg", {
      viewBox: `0 0 ${VIEW_WIDTH} ${VIEW_HEIGHT}`,
      class: "gravity-svg",
      role: "group",
      "aria-label": `Recurring themes as drifting clouds. ${laidOut.length} ${pluralize(laidOut.length, "cluster")}.`,
    });
    const defs = svg("defs");
    canvas.appendChild(defs);
    canvas.appendChild(
      svg("ellipse", {
        cx: VIEW_WIDTH / 2,
        cy: VIEW_HEIGHT / 2,
        rx: 440,
        ry: 236,
        class: "gravity-orbit",
      }),
    );
    canvas.appendChild(
      svg("ellipse", {
        cx: VIEW_WIDTH / 2,
        cy: VIEW_HEIGHT / 2,
        rx: 300,
        ry: 168,
        class: "gravity-orbit gravity-orbit--inner",
      }),
    );
    canvas.appendChild(
      svg("ellipse", {
        cx: VIEW_WIDTH / 2,
        cy: VIEW_HEIGHT / 2,
        rx: 170,
        ry: 100,
        class: "gravity-orbit gravity-orbit--inner",
      }),
    );
    for (const cloud of laidOut) {
      canvas.appendChild(buildCloud(defs, cloud));
    }
    root.appendChild(el("div", { class: "gravity-field" }, canvas));
  }

  const footer = el("div", { class: "lens-footer lens-footer--gravity" });
  const legend = el("div", { class: "lens-legend" });
  for (const state of STATE_ORDER) {
    legend.appendChild(legendItem(STATE_META[state].color, STATE_META[state].label));
  }
  footer.appendChild(legend);

  const footerSide = el("div", { class: "gravity-footer-side" });
  footerSide.appendChild(
    el("span", {
      class: "count-note",
      text: `${data.recurring_cluster_count} recurring ${pluralize(data.recurring_cluster_count, "theme")} · ${data.total_thoughts} ${pluralize(data.total_thoughts, "thought")} in ${data.window_days} days`,
    }),
  );
  if (data.muted_thought_count > 0) {
    footerSide.appendChild(
      el(
        "button",
        {
          type: "button",
          class: "quiet-link",
          onclick: () =>
            actions.openList({
              title: "Resting off the map",
              note: "One-off or quieter thoughts that haven't gathered enough weight yet. They stay out of the clouds — never lost.",
              thoughtIds: data.muted_thought_ids,
            }),
        },
        `${data.muted_thought_count} ${pluralize(data.muted_thought_count, "thought")} resting quietly`,
        el("span", { class: "quiet-link-arrow", "aria-hidden": "true", text: " ›" }),
      ),
    );
  }
  footer.appendChild(footerSide);
  root.appendChild(footer);

  container.appendChild(root);
  return undefined;
}
