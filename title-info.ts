// Shelf Roulette: movie and show genres (Supabase Edge Function, name it exactly: title-info)
//
// Asks The Movie Database (TMDB) about a title and returns its genres, and its keywords when asked. The TMDB key lives in this
// project's Edge Function secrets as TMDB_KEY, so it never reaches the app or GitHub.
// Until that secret exists, this answers "nokey" and the app simply leaves the genre blank.

const ALLOWED_ORIGIN = "https://wilwash3r3.github.io";
const BASE = Deno.env.get("SUPABASE_URL")!;
const SECRET: string = (() => {
  try { const k = JSON.parse(Deno.env.get("SUPABASE_SECRET_KEYS") || "{}"); if (k.default) return k.default; } catch { /* older name below */ }
  return Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") || "";
})();
const CORS = {
  "Access-Control-Allow-Origin": ALLOWED_ORIGIN, "Access-Control-Allow-Headers": "authorization, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS", "Vary": "Origin",
};
const reply = (status: number, body: unknown) => new Response(JSON.stringify(body), { status, headers: { ...CORS, "Content-Type": "application/json" } });

async function isMember(req: Request): Promise<number> {      // 200 yes, otherwise the status to answer with
  const auth = req.headers.get("Authorization") || ""; if (!/^Bearer .+/.test(auth)) return 401;
  const r = await fetch(BASE + "/auth/v1/user", { headers: { apikey: SECRET, Authorization: auth } }); if (!r.ok) return 401;
  const id = String((await r.json()).id || ""); if (!/^[0-9a-f-]{36}$/i.test(id)) return 401;
  const headers: Record<string, string> = { apikey: SECRET }; if (SECRET.startsWith("eyJ")) headers.Authorization = "Bearer " + SECRET;
  const m = await fetch(`${BASE}/rest/v1/household_members?select=household_id&user_id=eq.${id}&limit=1`, { headers });
  if (!m.ok) throw new Error("member check " + m.status);
  return (await m.json()).length ? 200 : 403;
}

const plain = (s: unknown) => String(s ?? "").toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/&/g, " and ")
  .replace(/[^a-z0-9]+/g, " ").replace(/\b(the|a|an)\b/g, " ").replace(/\s+/g, " ").trim();

type Hit = { id: number; title?: string; name?: string; original_title?: string; original_name?: string; release_date?: string; first_air_date?: string;
  genre_ids?: number[]; popularity?: number; overview?: string; original_language?: string; adult?: boolean };

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: CORS });
  if (req.method !== "POST") return reply(405, { message: "Use POST" });
  try {
    const ok = await isMember(req); if (ok !== 200) return reply(ok, { message: ok === 401 ? "Sign in first" : "Join a collection first" });
    const b = await req.json().catch(() => ({}));
    const title = String(b?.title ?? "").trim().slice(0, 200), kind = b?.kind === "tv" ? "tv" : "movie", year = /^(19|20)\d\d$/.test(String(b?.year ?? "")) ? String(b.year) : "";
    if (!title) return reply(400, { message: "Which title?" });
    const key = (Deno.env.get("TMDB_KEY") || "").trim(); if (!key) return reply(503, { code: "nokey", message: "The movie database isn't connected yet" });

    const q = new URLSearchParams({ query: title, include_adult: "false" });
    const headers: Record<string, string> = { Accept: "application/json" };
    if (/^[0-9a-f]{32}$/i.test(key)) q.set("api_key", key); else headers.Authorization = "Bearer " + key;    // TMDB offers both kinds of key
    const r = await fetch(`https://api.themoviedb.org/3/search/${kind}?${q}`, { headers, signal: AbortSignal.timeout(9000) });
    if (r.status === 401) return reply(503, { code: "nokey", message: "The movie database didn't accept its key" });
    if (!r.ok) return reply(r.status === 429 ? 429 : 502, { message: "The movie database didn't answer" });

    // Only an exact name counts. A wrong genre is worse than a blank one.
    const want = plain(title), when = (h: Hit) => String(h.release_date || h.first_air_date || "").slice(0, 4);
    const hits: Hit[] = ((await r.json())?.results || []).filter((h: Hit) => !h.adult && [h.title, h.name, h.original_title, h.original_name].some((t) => t && plain(t) === want));
    const best = (year && hits.find((h) => when(h) === year)) || (year ? hits.filter((h) => Math.abs(Number(when(h)) - Number(year)) <= 1) : hits).sort((x, y) => (y.popularity || 0) - (x.popularity || 0))[0];
    if (!best) return reply(200, { found: false });
    let keywords: string[] = [];
    if (b?.keywords === true) {
      const kq = q.has("api_key") ? "?api_key=" + encodeURIComponent(key) : "";
      const k = await fetch(`https://api.themoviedb.org/3/${kind}/${best.id}/keywords${kq}`, { headers, signal: AbortSignal.timeout(9000) });
      if (k.status === 429) return reply(429, { message: "The movie database is busy" });
      if (k.ok) { const j = await k.json(); keywords = (j.keywords || j.results || []).map((x: { name?: string }) => String(x?.name || "").toLowerCase().trim()).filter((x: string) => x && x.length <= 40).slice(0, 40); }
    }
    return reply(200, { keywords, found: true, id: best.id, year: when(best), genres: best.genre_ids || [], anime: best.original_language === "ja", overview: String(best.overview || "").slice(0, 400) });
  } catch (e) {
    console.error(e); return reply(500, { message: "The lookup didn't work. Try again in a minute." });
  }
});
