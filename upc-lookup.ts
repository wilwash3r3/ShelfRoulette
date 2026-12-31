// Shelf Roulette: barcode lookup (Supabase Edge Function, name it exactly: upc-lookup)
//
// Why it exists: the barcode service refuses calls from web pages, so our own server asks instead.
// Each barcode is looked up once and remembered in upc_lookups for everyone.
//
// There are no keys to paste. Supabase puts them in this function's environment by itself.

const ALLOWED_ORIGIN = "https://wilwash3r3.github.io";   // only pages on this site may call it from a browser
const RETRY_UNKNOWN_DAYS = 30;                           // ask again about a barcode nobody knew, a month later

const BASE = Deno.env.get("SUPABASE_URL")!;
const SECRET: string = (() => {
  try {
    const keys = JSON.parse(Deno.env.get("SUPABASE_SECRET_KEYS") || "{}");
    if (keys.default) return keys.default;
  } catch { /* fall through to the older name */ }
  return Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") || "";
})();

const CORS = {
  "Access-Control-Allow-Origin": ALLOWED_ORIGIN,
  "Access-Control-Allow-Headers": "authorization, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Vary": "Origin",
};
const reply = (status: number, body: unknown) =>
  new Response(JSON.stringify(body), { status, headers: { ...CORS, "Content-Type": "application/json" } });

// The server's own database access. New secret keys go in "apikey" only; older ones are also sent as a bearer token.
function db(path: string, init: RequestInit = {}) {
  const headers: Record<string, string> = { apikey: SECRET, "Content-Type": "application/json", ...(init.headers as Record<string, string> || {}) };
  if (SECRET.startsWith("eyJ")) headers.Authorization = "Bearer " + SECRET;
  return fetch(BASE + "/rest/v1/" + path, { ...init, headers });
}

// Who is calling? Ask Supabase to check the sign-in token, rather than trusting what it says about itself.
async function callerId(req: Request): Promise<string | null> {
  const auth = req.headers.get("Authorization") || "";
  if (!/^Bearer .+/.test(auth)) return null;
  const r = await fetch(BASE + "/auth/v1/user", { headers: { apikey: SECRET, Authorization: auth } });
  if (!r.ok) return null;
  const id = (await r.json()).id;
  return typeof id === "string" && /^[0-9a-f-]{36}$/i.test(id) ? id : null;
}

// The service writes some apostrophes as #, as in "Buddy#s"
const tidy = (s: unknown, max: number) =>
  String(s ?? "").replace(/(\w)#(?=s\b)/g, "$1'").replace(/\s+/g, " ").trim().slice(0, max);

// "Sing [Sing & Cheer Along Edition] (DVD)" -> "Sing & Cheer Along Edition"
function editionOf(title: string): string {
  const inside = title.match(/[(\[]([^()\[\]]*\bedition)\b/i);
  if (inside) return inside[1].trim();
  const after = title.match(/(?:\s[-–:]|,|:)\s*([^-–:,()\[\]]*\bedition)\b/i);
  if (after) return after[1].trim();
  const known = title.match(/\b((?:\d+(?:st|nd|rd|th) anniversary|collector'?s|special|limited|deluxe|extended|unrated|ultimate|anniversary|platinum|diamond|signature|steelbook|complete|game of the year)(?: [\w']+){0,2} edition)\b/i);
  return known ? known[1].trim() : "";
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: CORS });
  if (req.method !== "POST") return reply(405, { message: "Use POST" });
  try {
    const uid = await callerId(req);
    if (!uid) return reply(401, { message: "Sign in first" });

    const code = String((await req.json().catch(() => ({})))?.code ?? "");
    if (!/^[0-9]{8,14}$/.test(code)) return reply(400, { message: "That isn't a barcode" });

    const member = await db(`household_members?select=household_id&user_id=eq.${uid}&limit=1`);
    if (!member.ok) throw new Error("member check " + member.status);
    if (!(await member.json()).length) return reply(403, { message: "Join a collection first" });

    // 1. Has anyone looked this one up before?
    const seen = await db(`upc_lookups?select=title,edition,category,images,found,looked_up_at&code=eq.${code}`);
    if (!seen.ok) throw new Error("cache read " + seen.status);
    const [hit] = await seen.json();
    if (hit && (hit.found || Date.now() - Date.parse(hit.looked_up_at) < RETRY_UNKNOWN_DAYS * 86400000)) {
      const { looked_up_at: _, ...rest } = hit;
      return reply(200, rest);
    }

    // 2. No: ask the barcode service. Only the barcode number is sent. The free plan allows about 100 a day.
    const upc = code.length === 13 && code[0] === "0" ? code.slice(1) : code;
    const r = await fetch("https://api.upcitemdb.com/prod/trial/lookup?upc=" + upc, {
      headers: { Accept: "application/json" }, signal: AbortSignal.timeout(9000),
    });
    if (r.status === 429) return reply(429, { message: "The free lookup has hit its limit for today" });
    if (!r.ok && r.status !== 404 && r.status !== 400) return reply(502, { message: "The barcode service didn't answer" });
    const item = r.ok ? (await r.json())?.items?.[0] : null;

    const title = tidy(item?.title, 300);
    const row = {
      code, title, found: !!title,
      edition: editionOf(title).slice(0, 200) || null,
      category: tidy(item?.category, 300) || null,
      // Links only. Check the licensing before the app ever shows a store's pictures.
      images: (Array.isArray(item?.images) ? item.images : []).filter((u: unknown) => typeof u === "string" && /^https:\/\//.test(u) && u.length < 500).slice(0, 5),
      looked_up_at: new Date().toISOString(),
    };

    // 3. Remember the answer. If saving fails, the person still gets it.
    const saved = await db("upc_lookups?on_conflict=code", { method: "POST", headers: { Prefer: "resolution=merge-duplicates,return=minimal" }, body: JSON.stringify(row) });
    if (!saved.ok) console.error("cache write", saved.status, await saved.text());

    const { code: _c, looked_up_at: _l, ...out } = row;
    return reply(200, out);
  } catch (e) {
    console.error(e);                                     // details go to the function's log, not to the caller
    return reply(500, { message: "The lookup didn't work. Try again in a minute." });
  }
});
