import * as THREE from "../../vendor/three.module.js";
import { el } from "../dom.js";
import {
  EDGE_META,
  STATE_META,
  STATE_ORDER,
  formatDateTime,
  pluralize,
  snippet,
} from "../format.js";
import { emptyState, legendItem } from "../lens-ui.js";

const SCALE = 2.2;
const TIE_PRIORITY = ["tension", "decision", "anchor", "spark"];

function dominantForCluster(clusterId, points) {
  const counts = {};
  for (const point of points) {
    if (point.cluster_id === clusterId) {
      counts[point.state] = (counts[point.state] || 0) + 1;
    }
  }
  let winner = "spark";
  let best = -1;
  for (const state of TIE_PRIORITY) {
    const count = counts[state] || 0;
    if (count > best) {
      best = count;
      winner = state;
    }
  }
  return winner;
}

function clusterPayload(cluster, data) {
  return {
    ...cluster,
    dominant_state: dominantForCluster(cluster.id, data.points || []),
    terms: String(cluster.label).split(" · "),
    recency: undefined,
  };
}

function fallbackView(data, ctx) {
  const wrap = el(
    "div",
    { class: "headspace-fallback" },
    el("div", { class: "empty-orb", "aria-hidden": "true" }, el("span", { class: "empty-orb-dot" })),
    el("h4", { class: "empty-title", text: "3D view needs WebGL" }),
    el("p", {
      class: "empty-message",
      text: "This browser couldn't open a WebGL context. The clusters are still here — open one below, or try another browser.",
    }),
  );
  const clusters = data.clusters || [];
  if (clusters.length) {
    const list = el("div", { class: "headspace-fallback-list" });
    for (const cluster of clusters) {
      const dominant = dominantForCluster(cluster.id, data.points || []);
      list.appendChild(
        el(
          "button",
          {
            type: "button",
            class: "fallback-cluster",
            style: { "--state-color": STATE_META[dominant].color },
            onclick: () => ctx.actions.openCluster(clusterPayload(cluster, data)),
          },
          el("span", { class: "fallback-cluster-dot", "aria-hidden": "true" }),
          el("span", { class: "fallback-cluster-label", text: cluster.label }),
          el("span", {
            class: "fallback-cluster-meta",
            text: `${cluster.size} ${pluralize(cluster.size, "thought")}`,
          }),
        ),
      );
    }
    wrap.appendChild(list);
  }
  return wrap;
}

export function mountHeadspace(container, ctx) {
  const { data, thoughtsById, actions } = ctx;
  const root = el("div", { class: "lens-view lens-headspace" });
  const points = data.points || [];

  if (points.length === 0) {
    root.appendChild(
      emptyState(
        "The field is still",
        "Capture a few thoughts and they will gather here as floating bubbles, sized by weight and warmed by recency.",
      ),
    );
    container.appendChild(root);
    return undefined;
  }

  container.appendChild(root);

  let renderer;
  try {
    renderer = new THREE.WebGLRenderer({
      antialias: true,
      alpha: true,
      powerPreference: "high-performance",
    });
  } catch (error) {
    root.appendChild(fallbackView(data, ctx));
    return undefined;
  }
  renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 2));
  renderer.setClearColor(0x000000, 0);

  const canvas = renderer.domElement;
  canvas.className = "headspace-canvas";
  canvas.setAttribute("aria-hidden", "true");

  const stage = el("div", {
    class: "headspace-stage",
    role: "group",
    "aria-label": "3D bubble field of thoughts grouped by recurring theme. Cluster labels can focus the field.",
  });
  stage.appendChild(canvas);
  root.appendChild(stage);

  const scene = new THREE.Scene();
  scene.fog = new THREE.FogExp2(0x070c18, 0.03);
  const camera = new THREE.PerspectiveCamera(46, 1, 0.1, 60);
  const target = new THREE.Vector3(0, 0, 0);
  scene.add(new THREE.AmbientLight(0xbfd0ff, 0.8));
  const keyLight = new THREE.DirectionalLight(0xffffff, 2.3);
  keyLight.position.set(3.4, 4.2, 5);
  scene.add(keyLight);
  const rimLight = new THREE.DirectionalLight(0x7d9cff, 1.7);
  rimLight.position.set(-4, -2, -3);
  scene.add(rimLight);
  const warmLight = new THREE.DirectionalLight(0xffd9b0, 0.65);
  warmLight.position.set(-2, 3.4, 2.2);
  scene.add(warmLight);

  const shellGeometry = new THREE.IcosahedronGeometry(2.85, 1);
  const shellMaterial = new THREE.MeshBasicMaterial({
    color: 0x8ea6d8,
    wireframe: true,
    transparent: true,
    opacity: 0.055,
    depthWrite: false,
  });
  const shell = new THREE.Mesh(shellGeometry, shellMaterial);
  scene.add(shell);

  const pointById = new Map(points.map((point) => [point.thought_id, point]));
  const sphereGeometry = new THREE.SphereGeometry(1, 24, 18);
  const bubbleGroup = new THREE.Group();
  scene.add(bubbleGroup);
  const meshes = [];
  const colorCache = new Map();
  const colorFor = (state) => {
    if (!colorCache.has(state)) {
      colorCache.set(
        state,
        new THREE.Color((STATE_META[state] || STATE_META.spark).color),
      );
    }
    return colorCache.get(state);
  };

  points.forEach((point, index) => {
    const color = colorFor(point.state);
    const baseRadius = 0.075 + 0.03 * point.size;
    const baseOpacity = point.settled ? 0.78 : 0.95;
    const baseEmissive = 0.2 + 0.36 * point.recency;
    const coreMaterial = new THREE.MeshStandardMaterial({
      color,
      emissive: color,
      emissiveIntensity: baseEmissive,
      roughness: 0.34,
      metalness: 0.08,
      transparent: true,
      opacity: baseOpacity,
    });
    const core = new THREE.Mesh(sphereGeometry, coreMaterial);
    core.position.set(point.x * SCALE, point.y * SCALE, point.z * SCALE * 0.9);
    core.scale.setScalar(baseRadius);
    const baseHalo = 0.05 + 0.1 * point.recency + (point.bridge_count > 0 ? 0.03 : 0);
    const haloMaterial = new THREE.MeshBasicMaterial({
      color,
      transparent: true,
      opacity: baseHalo,
      blending: THREE.AdditiveBlending,
      depthWrite: false,
    });
    const halo = new THREE.Mesh(sphereGeometry, haloMaterial);
    halo.scale.setScalar(1.48);
    core.add(halo);
    core.userData = {
      point,
      baseRadius,
      baseOpacity,
      baseEmissive,
      baseHalo,
      coreMaterial,
      haloMaterial,
      phase: (index * 1.7) % (Math.PI * 2),
      dimmed: false,
    };
    meshes.push(core);
    bubbleGroup.add(core);
  });

  const bridgeObjects = [];
  for (const bridge of data.bridges || []) {
    const fromPoint = pointById.get(bridge.from_thought_id);
    const toPoint = pointById.get(bridge.to_thought_id);
    if (!fromPoint || !toPoint) continue;
    const from = new THREE.Vector3(fromPoint.x * SCALE, fromPoint.y * SCALE, fromPoint.z * SCALE * 0.9);
    const to = new THREE.Vector3(toPoint.x * SCALE, toPoint.y * SCALE, toPoint.z * SCALE * 0.9);
    const geometry = new THREE.BufferGeometry().setFromPoints([from, to]);
    const color = new THREE.Color((EDGE_META[bridge.kind] || EDGE_META.echoes).color);
    const accepted = bridge.status === "accepted";
    const material = accepted
      ? new THREE.LineBasicMaterial({ color, transparent: true, opacity: 0.55 })
      : new THREE.LineDashedMaterial({
          color,
          transparent: true,
          opacity: 0.42,
          dashSize: 0.06,
          gapSize: 0.08,
        });
    const line = new THREE.Line(geometry, material);
    if (!accepted) line.computeLineDistances();
    line.userData = { bridge, baseOpacity: material.opacity };
    scene.add(line);
    bridgeObjects.push(line);
  }

  const labelLayer = el("div", { class: "headspace-labels" });
  const labelByCluster = new Map();
  const labelPositions = new Map();
  const clusters = data.clusters || [];
  for (const cluster of clusters) {
    const dominant = dominantForCluster(cluster.id, points);
    const label = el(
      "button",
      {
        type: "button",
        class: "headspace-label",
        "aria-pressed": "false",
        dataset: { clusterId: cluster.id },
        title: `Focus on ${cluster.label}`,
      },
      el("span", {
        class: "headspace-label-dot",
        style: { background: STATE_META[dominant].color },
        "aria-hidden": "true",
      }),
      el("span", { text: cluster.label }),
    );
    label.addEventListener("click", (event) => {
      event.stopPropagation();
      toggleFocus(cluster.id);
    });
    labelByCluster.set(cluster.id, label);
    labelLayer.appendChild(label);
    labelPositions.set(
      cluster.id,
      new THREE.Vector3(
        cluster.center.x * SCALE,
        cluster.center.y * SCALE + 0.36,
        cluster.center.z * SCALE * 0.9,
      ),
    );
  }
  stage.appendChild(labelLayer);

  const focusBar = el("div", { class: "headspace-focus", hidden: true });
  stage.appendChild(focusBar);
  const tooltip = el("div", { class: "headspace-tooltip", hidden: true });
  stage.appendChild(tooltip);
  stage.appendChild(
    el("div", {
      class: "headspace-hint",
      text: "drag to drift · scroll to zoom · click a bubble",
    }),
  );

  const validFocus = (value) => Boolean(value) && clusters.some((cluster) => cluster.id === value);
  let focusId = validFocus(ctx.focusClusterId) ? ctx.focusClusterId : null;

  function updateFocusUi() {
    for (const [clusterId, label] of labelByCluster.entries()) {
      const active = clusterId === focusId;
      label.classList.toggle("is-focused", active);
      label.classList.toggle("is-dimmed", Boolean(focusId) && !active);
      label.setAttribute("aria-pressed", active ? "true" : "false");
    }
    if (!focusId) {
      focusBar.hidden = true;
      focusBar.replaceChildren();
      return;
    }
    const cluster = clusters.find((item) => item.id === focusId);
    focusBar.hidden = false;
    focusBar.replaceChildren(
      el(
        "span",
        { class: "headspace-focus-text" },
        el("span", { class: "headspace-focus-eyebrow", text: "Focus" }),
        cluster.label,
      ),
      el(
        "button",
        {
          type: "button",
          class: "chip-button",
          onclick: () => actions.openCluster(clusterPayload(cluster, data)),
        },
        "Inspect",
      ),
      el(
        "button",
        {
          type: "button",
          class: "chip-button chip-button--quiet",
          onclick: () => setFocus(null),
        },
        "Clear",
      ),
    );
  }

  function applyFocus() {
    for (const mesh of meshes) {
      const item = mesh.userData;
      const member = !focusId || item.point.cluster_id === focusId;
      item.coreMaterial.opacity = member ? item.baseOpacity : item.baseOpacity * 0.12;
      item.coreMaterial.emissiveIntensity = member ? item.baseEmissive : 0.05;
      item.haloMaterial.opacity = member ? item.baseHalo : 0.006;
      item.dimmed = !member;
    }
    for (const line of bridgeObjects) {
      const bridge = line.userData.bridge;
      const connected =
        !focusId || bridge.from_cluster_id === focusId || bridge.to_cluster_id === focusId;
      line.material.opacity = connected
        ? line.userData.baseOpacity
        : line.userData.baseOpacity * 0.12;
    }
    updateFocusUi();
  }

  function setFocus(nextId) {
    focusId = validFocus(nextId) ? nextId : null;
    applyFocus();
    actions.setFocusCluster(focusId);
  }

  function toggleFocus(clusterId) {
    setFocus(focusId === clusterId ? null : clusterId);
  }

  let theta = 0.55;
  let phi = 1.16;
  let radius = 4.05;

  function updateCamera() {
    const sinPhi = Math.sin(phi);
    camera.position.set(
      radius * sinPhi * Math.sin(theta),
      radius * Math.cos(phi),
      radius * sinPhi * Math.cos(theta),
    );
    camera.lookAt(target);
  }

  let viewWidth = 1;
  let viewHeight = 1;
  function resize() {
    const rect = stage.getBoundingClientRect();
    viewWidth = Math.max(1, Math.round(rect.width));
    viewHeight = Math.max(1, Math.round(rect.height));
    renderer.setSize(viewWidth, viewHeight, false);
    camera.aspect = viewWidth / viewHeight;
    camera.updateProjectionMatrix();
  }
  resize();
  radius = Math.min(7.2, 4.05 * Math.max(1, 1.2 / (viewWidth / viewHeight)));
  const resizeObserver = new ResizeObserver(resize);
  resizeObserver.observe(stage);

  const pointer = { active: false, moved: false, x: 0, y: 0, downX: 0, downY: 0 };
  let hoveredMesh = null;
  let hoveredId = null;
  const raycaster = new THREE.Raycaster();
  const pointerVector = new THREE.Vector2();

  function intersectionsAt(clientX, clientY) {
    const rect = canvas.getBoundingClientRect();
    pointerVector.x = ((clientX - rect.left) / rect.width) * 2 - 1;
    pointerVector.y = -((clientY - rect.top) / rect.height) * 2 + 1;
    raycaster.setFromCamera(pointerVector, camera);
    return raycaster.intersectObjects(meshes, false);
  }

  function pickAt(clientX, clientY) {
    const hits = intersectionsAt(clientX, clientY);
    return hits.length ? hits[0].object : null;
  }

  function hideTooltip() {
    tooltip.hidden = true;
    hoveredId = null;
  }

  function showTooltip(mesh, clientX, clientY) {
    if (!mesh) {
      hideTooltip();
      return;
    }
    const { point } = mesh.userData;
    if (hoveredId !== point.thought_id) {
      hoveredId = point.thought_id;
      const thought = thoughtsById.get(point.thought_id);
      const meta = STATE_META[point.state] || STATE_META.spark;
      tooltip.replaceChildren(
        el(
          "span",
          { class: "headspace-tooltip-meta" },
          el("span", {
            class: "status-dot",
            style: { background: meta.color },
            "aria-hidden": "true",
          }),
          `${meta.label}${thought ? ` · ${formatDateTime(thought.created_at)}` : ""}`,
        ),
        el("span", {
          class: "headspace-tooltip-text",
          text: thought ? snippet(thought.content, 92) : "Open thought",
        }),
      );
    }
    const rect = stage.getBoundingClientRect();
    tooltip.hidden = false;
    const tipHeight = tooltip.offsetHeight || 88;
    let left = clientX - rect.left + 16;
    let top = clientY - rect.top - 14;
    if (left + 236 > rect.width) left = clientX - rect.left - 236;
    if (top + tipHeight > rect.height - 8) top = rect.height - tipHeight - 8;
    tooltip.style.left = `${Math.max(8, left)}px`;
    tooltip.style.top = `${Math.max(8, top)}px`;
  }

  function onPointerDown(event) {
    if (event.pointerType === "mouse" && event.button !== 0) return;
    pointer.active = true;
    pointer.moved = false;
    pointer.x = event.clientX;
    pointer.y = event.clientY;
    pointer.downX = event.clientX;
    pointer.downY = event.clientY;
    canvas.setPointerCapture?.(event.pointerId);
    stage.classList.add("is-dragging");
    hideTooltip();
  }

  function onPointerMove(event) {
    if (pointer.active) {
      const dx = event.clientX - pointer.x;
      const dy = event.clientY - pointer.y;
      pointer.x = event.clientX;
      pointer.y = event.clientY;
      if (Math.abs(event.clientX - pointer.downX) + Math.abs(event.clientY - pointer.downY) > 4) {
        pointer.moved = true;
      }
      if (pointer.moved) {
        theta -= dx * 0.006;
        phi = Math.max(0.35, Math.min(2.45, phi - dy * 0.004));
        hoveredMesh = null;
        hideTooltip();
      }
      return;
    }
    const mesh = pickAt(event.clientX, event.clientY);
    hoveredMesh = mesh;
    showTooltip(mesh, event.clientX, event.clientY);
    canvas.style.cursor = mesh ? "pointer" : "grab";
  }

  function onPointerUp(event) {
    if (!pointer.active) return;
    const wasClick = !pointer.moved;
    pointer.active = false;
    stage.classList.remove("is-dragging");
    canvas.releasePointerCapture?.(event.pointerId);
    if (wasClick) {
      const mesh = pickAt(event.clientX, event.clientY);
      if (mesh) actions.openThought(mesh.userData.point.thought_id);
    }
  }

  function onPointerCancel() {
    pointer.active = false;
    stage.classList.remove("is-dragging");
  }

  function onPointerLeave() {
    if (pointer.active) return;
    hoveredMesh = null;
    hideTooltip();
  }

  function onWheel(event) {
    event.preventDefault();
    radius = Math.max(2.3, Math.min(7.6, radius * Math.exp(event.deltaY * 0.0012)));
  }

  canvas.addEventListener("pointerdown", onPointerDown);
  canvas.addEventListener("pointermove", onPointerMove);
  canvas.addEventListener("pointerup", onPointerUp);
  canvas.addEventListener("pointercancel", onPointerCancel);
  canvas.addEventListener("pointerleave", onPointerLeave);
  canvas.addEventListener("wheel", onWheel, { passive: false });

  const projected = new THREE.Vector3();
  function positionLabels() {
    for (const [clusterId, label] of labelByCluster.entries()) {
      const world = labelPositions.get(clusterId);
      projected.copy(world).project(camera);
      const behind = projected.z > 1;
      label.style.visibility = behind ? "hidden" : "visible";
      if (behind) continue;
      const x = (projected.x * 0.5 + 0.5) * viewWidth;
      const y = (-projected.y * 0.5 + 0.5) * viewHeight;
      label.style.transform = `translate(-50%, -50%) translate(${x.toFixed(1)}px, ${y.toFixed(1)}px)`;
      label.style.zIndex = String(400 - Math.round(projected.z * 150));
    }
  }

  let animationId = 0;
  let lastFrame = performance.now();
  const reduceMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches;

  function frame(now) {
    animationId = requestAnimationFrame(frame);
    const delta = Math.min(64, now - lastFrame);
    lastFrame = now;
    if (!pointer.active && !reduceMotion) theta += delta * 0.000055;
    if (!reduceMotion) {
      for (const mesh of meshes) {
        const item = mesh.userData;
        const pulse = item.point.active ? 1 + 0.055 * Math.sin(now * 0.0017 + item.phase) : 1;
        const hoverBoost = mesh === hoveredMesh && !item.dimmed ? 1.16 : 1;
        mesh.scale.setScalar(item.baseRadius * pulse * hoverBoost);
      }
      shell.rotation.y += delta * 0.000018;
      shell.rotation.x += delta * 0.000007;
    }
    updateCamera();
    renderer.render(scene, camera);
    positionLabels();
  }

  const footer = el("div", { class: "lens-footer lens-footer--headspace" });
  const legend = el("div", { class: "lens-legend" });
  for (const state of STATE_ORDER) {
    legend.appendChild(legendItem(STATE_META[state].color, STATE_META[state].label));
  }
  legend.appendChild(el("span", { class: "legend-sep", "aria-hidden": "true" }));
  legend.appendChild(legendItem("#9fb4ff", "suggested bridge", "line-dotted"));
  legend.appendChild(legendItem("#9fb4ff", "accepted bridge", "line-solid"));
  footer.appendChild(legend);
  footer.appendChild(
    el("span", {
      class: "count-note",
      text: `${points.length} ${pluralize(points.length, "thought")} · ${clusters.length} ${pluralize(clusters.length, "cluster")} · ${(data.bridges || []).length} ${pluralize((data.bridges || []).length, "bridge")}`,
    }),
  );
  root.appendChild(footer);

  applyFocus();
  updateCamera();
  animationId = requestAnimationFrame(frame);

  return () => {
    cancelAnimationFrame(animationId);
    resizeObserver.disconnect();
    canvas.removeEventListener("pointerdown", onPointerDown);
    canvas.removeEventListener("pointermove", onPointerMove);
    canvas.removeEventListener("pointerup", onPointerUp);
    canvas.removeEventListener("pointercancel", onPointerCancel);
    canvas.removeEventListener("pointerleave", onPointerLeave);
    canvas.removeEventListener("wheel", onWheel);
    const geometries = new Set();
    const materials = new Set();
    scene.traverse((object) => {
      if (object.geometry) geometries.add(object.geometry);
      if (object.material) {
        const list = Array.isArray(object.material) ? object.material : [object.material];
        for (const material of list) materials.add(material);
      }
    });
    for (const geometry of geometries) geometry.dispose();
    for (const material of materials) material.dispose();
    renderer.dispose();
    renderer.forceContextLoss?.();
  };
}
