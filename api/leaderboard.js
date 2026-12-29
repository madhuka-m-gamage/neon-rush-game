const KEY = "nsr:leaderboard:v1";
const SEED_ENTRIES = [
  { name: "APEX-01", score: 4200, route: 4, deliveries: 6 },
  { name: "VANCE-ER", score: 2650, route: 3, deliveries: 4 },
  { name: "SIREN-X", score: 1400, route: 2, deliveries: 2 },
];

let memoryBoard = SEED_ENTRIES.map((e) => ({ ...e }));

function getRedisConfig() {
  const url = process.env.KV_REST_API_URL || process.env.UPSTASH_REDIS_REST_URL;
  const token = process.env.KV_REST_API_TOKEN || process.env.UPSTASH_REDIS_REST_TOKEN;
  return url && token ? { url: url.replace(/\/$/, ""), token } : null;
}

async function readBoard() {
  const redis = getRedisConfig();
  if (!redis) {
    return { persistence: "memory", entries: [...memoryBoard] };
  }
  try {
    const resp = await fetch(`${redis.url}/get/${encodeURIComponent(KEY)}`, {
      headers: { Authorization: `Bearer ${redis.token}` },
    });
    if (!resp.ok) {
      return { persistence: "memory-fallback", entries: [...memoryBoard] };
    }
    const data = await resp.json();
    if (!data || !data.result) {
      return { persistence: "redis", entries: [...SEED_ENTRIES] };
    }
    const parsed = typeof data.result === "string" ? JSON.parse(data.result) : data.result;
    return {
      persistence: "redis",
      entries: Array.isArray(parsed) && parsed.length ? parsed : [...SEED_ENTRIES],
    };
  } catch {
    return { persistence: "memory-fallback", entries: [...memoryBoard] };
  }
}

async function writeBoard(entries) {
  memoryBoard = entries;
  const redis = getRedisConfig();
  if (!redis) return "memory";
  try {
    const resp = await fetch(`${redis.url}/set/${encodeURIComponent(KEY)}`, {
      method: "POST",
      headers: {
        Authorization: `Bearer ${redis.token}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify(JSON.stringify(entries)),
    });
    return resp.ok ? "redis" : "memory-fallback";
  } catch {
    return "memory-fallback";
  }
}

function sanitizeName(raw) {
  const cleaned = String(raw || "")
    .toUpperCase()
    .replace(/[^A-Z0-9_-]/g, "")
    .slice(0, 12);
  return cleaned.length >= 2 ? cleaned : "MEDIC-01";
}

function clampInt(val, min, max, fallback) {
  const n = Number(val);
  if (!Number.isFinite(n)) return fallback;
  return Math.max(min, Math.min(max, Math.trunc(n)));
}

module.exports = async function handler(req, res) {
  res.setHeader("Access-Control-Allow-Origin", "*");
  res.setHeader("Access-Control-Allow-Methods", "GET, POST, OPTIONS");
  res.setHeader("Access-Control-Allow-Headers", "Content-Type");
  res.setHeader("Cache-Control", "no-store");

  if (req.method === "OPTIONS") {
    return res.status(204).end();
  }

  if (req.method === "GET") {
    const { persistence, entries } = await readBoard();
    const sorted = [...entries].sort((a, b) => b.score - a.score).slice(0, 10);
    return res.status(200).json({ ok: true, persistence, entries: sorted });
  }

  if (req.method === "POST") {
    let body = {};
    try {
      body = typeof req.body === "string" ? JSON.parse(req.body || "{}") : req.body || {};
    } catch {
      return res.status(400).json({ ok: false, error: "Invalid JSON body" });
    }

    const name = sanitizeName(body.name);
    const score = clampInt(body.score, 0, 99999999, 0);
    const route = clampInt(body.route, 1, 99, 1);
    const deliveries = clampInt(body.deliveries, 0, 999999, 0);

    if (score <= 0) {
      return res.status(400).json({ ok: false, error: "Score must be positive" });
    }

    const { entries } = await readBoard();
    const existingIdx = entries.findIndex((e) => e.name === name);
    if (existingIdx >= 0) {
      if (score > entries[existingIdx].score) {
        entries[existingIdx] = { name, score, route, deliveries };
      }
    } else {
      entries.push({ name, score, route, deliveries });
    }

    const top10 = entries.sort((a, b) => b.score - a.score).slice(0, 10);
    const persistence = await writeBoard(top10);
    return res.status(200).json({ ok: true, persistence, entries: top10 });
  }

  return res.status(405).json({ ok: false, error: "Method not allowed" });
};
