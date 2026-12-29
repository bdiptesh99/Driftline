async function request(path, options = {}) {
  const headers = { Accept: "application/json", ...(options.headers || {}) };
  if (options.body) headers["Content-Type"] = "application/json";
  let response;
  try {
    response = await fetch(path, { ...options, headers });
  } catch (error) {
    throw new Error("Could not reach the local Driftline server.", { cause: error });
  }
  if (!response.ok) {
    let detail = `Request failed (${response.status})`;
    try {
      const data = await response.json();
      if (typeof data?.detail === "string") {
        detail = data.detail;
      } else if (Array.isArray(data?.detail) && data.detail[0]?.msg) {
        detail = String(data.detail[0].msg).replace(/^Value error,\s*/, "");
      }
    } catch {
      // Keep the generic status message when the body is not JSON.
    }
    throw new Error(detail);
  }
  if (response.status === 204) return null;
  return response.json();
}

export const api = {
  health: () => request("/api/health"),
  thoughts: () => request("/api/thoughts"),
  capture: (content, temperature) =>
    request("/api/thoughts", {
      method: "POST",
      body: JSON.stringify(
        temperature === null || temperature === undefined
          ? { content }
          : { content, temperature },
      ),
    }),
  setState: (thoughtId, state) =>
    request(`/api/thoughts/${encodeURIComponent(thoughtId)}/state`, {
      method: "PATCH",
      body: JSON.stringify({ state }),
    }),
  edges: () => request("/api/edges"),
  acceptEdge: (edgeId) =>
    request(`/api/edges/${encodeURIComponent(edgeId)}/accept`, { method: "POST" }),
  rejectEdge: (edgeId) =>
    request(`/api/edges/${encodeURIComponent(edgeId)}/reject`, { method: "POST" }),
  runInference: () => request("/api/inference/run", { method: "POST" }),
  lens: (name, days = 30) =>
    request(`/api/lenses/${encodeURIComponent(name)}?days=${encodeURIComponent(days)}`),
};
