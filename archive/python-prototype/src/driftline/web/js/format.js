export const STATE_META = {
  spark: {
    label: "Spark",
    color: "#f4c768",
    blurb: "open, curious, unfinished",
  },
  tension: {
    label: "Tension",
    color: "#ff7a93",
    blurb: "friction, worry, unresolved",
  },
  anchor: {
    label: "Anchor",
    color: "#58d6bd",
    blurb: "grounded, steady, clear",
  },
  decision: {
    label: "Decision",
    color: "#b39cff",
    blurb: "crystallized direction",
  },
};

export const STATE_ORDER = ["spark", "tension", "anchor", "decision"];

export const STATE_HEX = {
  spark: 0xf4c768,
  tension: 0xff7a93,
  anchor: 0x58d6bd,
  decision: 0xb39cff,
};

export const EDGE_META = {
  echoes: {
    label: "Echoes",
    glyph: "≈",
    color: "#8fb7ff",
    blurb: "a shared theme returning",
  },
  pulls_toward: {
    label: "Pulls toward",
    glyph: "→",
    color: "#b39cff",
    blurb: "an earlier thought leaning into a later decision",
  },
  rubs_against: {
    label: "Rubs against",
    glyph: "≠",
    color: "#ff7a93",
    blurb: "friction on a shared theme",
  },
  steadies: {
    label: "Steadies",
    glyph: "~",
    color: "#58d6bd",
    blurb: "a later reflection calming an earlier tension",
  },
};

export const EDGE_HEX = {
  echoes: 0x8fb7ff,
  pulls_toward: 0xb39cff,
  rubs_against: 0xff7a93,
  steadies: 0x58d6bd,
};

export const BAND_META = {
  tense: {
    label: "Tense",
    color: "#7fa6d9",
    range: "1 – 2.5",
    blurb: "heavy, foggy",
  },
  neutral: {
    label: "Neutral",
    color: "#c8b6ff",
    range: "2.5 – 3.5",
    blurb: "even, in between",
  },
  calm: {
    label: "Calm",
    color: "#ffcf7a",
    range: "3.5 – 5",
    blurb: "clear, settled",
  },
};

export const TEMP_SCALE_COLORS = {
  1: "#7fa6d9",
  2: "#93a9da",
  3: "#c8b6ff",
  4: "#f5c98f",
  5: "#ffcf7a",
};

export const LENSES = {
  gravity: {
    label: "Gravity",
    heading: "Gravity",
    sub: "What keeps pulling your attention back.",
    caption:
      "Bubble size is recurrence · glow is recency · one-off thoughts stay muted off the map.",
  },
  trajectory: {
    label: "Trajectory",
    heading: "Trajectory",
    sub: "How fragments gather into threads — and where they crystallize into decisions.",
    caption:
      "Left is 30 days ago, right is now · dotted links are suggestions only, never applied on their own.",
  },
  temperature: {
    label: "Temperature",
    heading: "Temperature",
    sub: "Where the fog sits, and what steadily clears it.",
    caption:
      "Self-reported temperature glows solid · inferred warmth is hollow and clearly marked.",
  },
  headspace: {
    label: "Headspace",
    heading: "Headspace",
    sub: "A field of the last 30 days, shaped by weight, bridges, and recency.",
    caption:
      "Drag to drift · scroll to zoom · click a bubble to inspect · pick a cluster label to focus.",
  },
};

export function clamp(value, low, high) {
  return Math.max(low, Math.min(high, value));
}

export function pluralize(count, singular, plural = `${singular}s`) {
  return count === 1 ? singular : plural;
}

export function snippet(text, maxLength = 84) {
  const collapsed = String(text ?? "").replace(/\s+/g, " ").trim();
  if (collapsed.length <= maxLength) return collapsed;
  return `${collapsed.slice(0, maxLength - 1).trimEnd()}…`;
}

function parseDate(value) {
  if (typeof value === "string" && /^\d{4}-\d{2}-\d{2}$/.test(value)) {
    const [year, month, day] = value.split("-").map(Number);
    return new Date(year, month - 1, day);
  }
  return new Date(value);
}

export function formatDay(value) {
  const date = parseDate(value);
  if (Number.isNaN(date.getTime())) return "";
  return new Intl.DateTimeFormat(undefined, {
    month: "short",
    day: "numeric",
  }).format(date);
}

export function formatDateTime(value) {
  const date = parseDate(value);
  if (Number.isNaN(date.getTime())) return "";
  return new Intl.DateTimeFormat(undefined, {
    month: "short",
    day: "numeric",
    year: "numeric",
    hour: "numeric",
    minute: "2-digit",
  }).format(date);
}

export function formatShortDate(value) {
  return formatDay(value);
}

export function formatTemperature(value) {
  if (value === null || value === undefined) return "unset";
  const number = Number(value);
  if (Number.isInteger(number)) return String(number);
  return number.toFixed(1);
}

export function temperatureWord(value) {
  if (value <= 2.5) return "tense";
  if (value >= 3.5) return "calm";
  return "neutral";
}

export function temperatureBand(value) {
  if (value <= 2.5) return "tense";
  if (value >= 3.5) return "calm";
  return "neutral";
}

export function confidencePercent(value) {
  if (value === null || value === undefined) return "";
  return `${Math.round(Number(value) * 100)}%`;
}

export function truncate(text, maxLength) {
  const value = String(text ?? "");
  if (value.length <= maxLength) return value;
  return `${value.slice(0, maxLength - 1).trimEnd()}…`;
}
