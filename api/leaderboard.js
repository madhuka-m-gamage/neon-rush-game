const KEY = "nsr:leaderboard:v1";
const SEED_ENTRIES = [
  { name: "APEX-01", score: 4200, route: 4, deliveries: 6 },
  { name: "VANCE-ER", score: 2650, route: 3, deliveries: 4 },
  { name: "SIREN-X", score: 1400, route: 2, deliveries: 2 },
];

let memoryBoard = SEED_ENTRIES.map((e) => ({ ...e }));
let cachedGcpToken = null;
let cachedGcpExpiry = 0;

function getWifConfig() {
  const projectId = process.env.GCP_PROJECT_ID;
  const projectNumber = process.env.GCP_PROJECT_NUMBER;
  const poolId = process.env.GCP_WORKLOAD_IDENTITY_POOL_ID;
  const providerId = process.env.GCP_WORKLOAD_IDENTITY_POOL_PROVIDER_ID;
  const saEmail = process.env.GCP_SERVICE_ACCOUNT_EMAIL;
  if (!projectId || !projectNumber || !poolId || !providerId || !saEmail) {
    return null;
  }
  return { projectId, projectNumber, poolId, providerId, saEmail };
}

async function getFirestoreAccessToken(oidcToken, wif) {
  if (cachedGcpToken && Date.now() < cachedGcpExpiry - 60000) {
    return cachedGcpToken;
  }
  const audience = `//iam.googleapis.com/projects/${wif.projectNumber}/locations/global/workloadIdentityPools/${wif.poolId}/providers/${wif.providerId}`;
  const stsResp = await fetch("https://sts.googleapis.com/v1/token", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({
      grant_type: "urn:ietf:params:oauth:grant-type:token-exchange",
      audience,
      scope: "https://www.googleapis.com/auth/cloud-platform",
      requested_token_type: "urn:ietf:params:oauth:token-type:access_token",
      subject_token_type: "urn:ietf:params:oauth:token-type:jwt",
      subject_token: oidcToken,
    }),
  });
  if (!stsResp.ok) {
    const errText = await stsResp.text();
    throw new Error(`STS token exchange failed: ${stsResp.status} ${errText}`);
  }
  const stsData = await stsResp.json();
  const iamResp = await fetch(
    `https://iamcredentials.googleapis.com/v1/projects/-/serviceAccounts/${encodeURIComponent(wif.saEmail)}:generateAccessToken`,
    {
      method: "POST",
      headers: {
        Authorization: `Bearer ${stsData.access_token}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        scope: ["https://www.googleapis.com/auth/datastore"],
      }),
    }
  );
  if (!iamResp.ok) {
    const errText = await iamResp.text();
    throw new Error(`IAM generateAccessToken failed: ${iamResp.status} ${errText}`);
  }
  const iamData = await iamResp.json();
  cachedGcpToken = iamData.accessToken;
  cachedGcpExpiry = iamData.expireTime ? Date.parse(iamData.expireTime) : Date.now() + 3000000;
  return cachedGcpToken;
}

function getFirestoreDocUrl(projectId) {
  return `https://firestore.googleapis.com/v1/projects/${encodeURIComponent(projectId)}/databases/(default)/documents/leaderboards/global`;
}

async function readFirestore(token, projectId) {
  const resp = await fetch(getFirestoreDocUrl(projectId), {
    headers: { Authorization: `Bearer ${token}` },
  });
  if (resp.status === 404) {
    return SEED_ENTRIES.map((e) => ({ ...e }));
  }
  if (!resp.ok) {
    throw new Error(`Firestore GET failed: ${resp.status}`);
  }
  const doc = await resp.json();
  const raw = doc && doc.fields && doc.fields.entriesJson && doc.fields.entriesJson.stringValue;
  if (!raw) return SEED_ENTRIES.map((e) => ({ ...e }));
  const parsed = JSON.parse(raw);
  return Array.isArray(parsed) && parsed.length ? parsed : SEED_ENTRIES.map((e) => ({ ...e }));
}

async function writeFirestore(token, projectId, entries) {
  const url = `${getFirestoreDocUrl(projectId)}?updateMask.fieldPaths=entriesJson&updateMask.fieldPaths=updatedAt`;
  const resp = await fetch(url, {
    method: "PATCH",
    headers: {
      Authorization: `Bearer ${token}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      fields: {
        entriesJson: { stringValue: JSON.stringify(entries) },
        updatedAt: { stringValue: new Date().toISOString() },
      },
    }),
  });
  if (!resp.ok) {
    throw new Error(`Firestore PATCH failed: ${resp.status}`);
  }
}

function getRedisConfig() {
  const url = process.env.KV_REST_API_URL || process.env.UPSTASH_REDIS_REST_URL;
  const token = process.env.KV_REST_API_TOKEN || process.env.UPSTASH_REDIS_REST_TOKEN;
  return url && token ? { url: url.replace(/\/$/, ""), token } : null;
}

async function readBoard(req) {
  const wif = getWifConfig();
  const oidcToken = (req && req.headers && req.headers["x-vercel-oidc-token"]) || process.env.VERCEL_OIDC_TOKEN || null;
  if (wif && oidcToken) {
    try {
      const token = await getFirestoreAccessToken(oidcToken, wif);
      const entries = await readFirestore(token, wif.projectId);
      return { persistence: "firestore", entries };
    } catch (err) {
      console.error("[leaderboard] firestore read fallback:", err && err.message ? err.message : String(err));
    }
  } else if (wif && !oidcToken) {
    console.error("[leaderboard] missing oidc token");
  }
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

async function writeBoard(req, entries) {
  memoryBoard = entries;
  const wif = getWifConfig();
  const oidcToken = (req && req.headers && req.headers["x-vercel-oidc-token"]) || process.env.VERCEL_OIDC_TOKEN || null;
  if (wif && oidcToken) {
    try {
      const token = await getFirestoreAccessToken(oidcToken, wif);
      await writeFirestore(token, wif.projectId, entries);
      return "firestore";
    } catch (err) {
      console.error("[leaderboard] firestore write fallback:", err && err.message ? err.message : String(err));
    }
  } else if (wif && !oidcToken) {
    console.error("[leaderboard] missing oidc token on write");
  }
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
    const { persistence, entries } = await readBoard(req);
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

    const { entries } = await readBoard(req);
    const existingIdx = entries.findIndex((e) => e.name === name);
    if (existingIdx >= 0) {
      if (score > entries[existingIdx].score) {
        entries[existingIdx] = { name, score, route, deliveries };
      }
    } else {
      entries.push({ name, score, route, deliveries });
    }

    const top10 = entries.sort((a, b) => b.score - a.score).slice(0, 10);
    const persistence = await writeBoard(req, top10);
    return res.status(200).json({ ok: true, persistence, entries: top10 });
  }

  return res.status(405).json({ ok: false, error: "Method not allowed" });
};
