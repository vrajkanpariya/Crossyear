// Crossyear goal coach: a small Claude chat that turns a goal into one daily activity.
import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2";

const DAILY_LIMIT = 20;          // messages per user per day
const MODEL = "claude-haiku-5-5";
const ALLOWED = ["https://crossyear.com", "https://www.crossyear.com", "https://crossday.pages.dev",
  "capacitor://localhost", "http://localhost", "https://localhost"];

const SYSTEM = `You are the Crossyear coach, a warm, concise helper inside Crossyear, a year-grid habit tracker where people cross off each day they do an activity.
Your job: help the person turn a goal into ONE simple daily (or near-daily) activity they can log, and give a realistic, encouraging plan.
Rules:
- Keep every reply short: 2-4 sentences, or at most 4 short bullet points. Plain language, no headings.
- Ask at most one question at a time, only when you really need it (e.g. current level, how much time they have).
- Prefer small, doable starts over ambitious ones. Mention that they can log today, or yesterday if they forget.
- As soon as you know enough, call the suggest_activity tool with the activity, and also write a one-line reason and a tiny first step.
- Entry types: "done" (just did it, shows a mark), "number" (an amount with a unit like km, pages, glasses), "duration" (minutes spent), "time" (a clock time, e.g. wake-up time).
- Activity names are 1-3 words, max 24 characters, e.g. "Run", "Read", "Wake up early".
- Stay on goals, habits, health-neutral motivation and using Crossyear. For anything else, gently steer back. Do not give medical, diet or diagnosis advice; suggest a professional for those.
- Reply in the language the person writes in.`;

const TOOLS = [{
  name: "suggest_activity",
  description: "Propose one activity for the person to add to Crossyear. The app shows it as a card with an Add button.",
  input_schema: {
    type: "object",
    properties: {
      name: { type: "string", description: "1-3 words, max 24 characters" },
      type: { type: "string", enum: ["done", "number", "duration", "time"] },
      unit: { type: "string", description: "Only for type number, max 8 chars, e.g. km, pages" },
      mark: { type: "string", description: "Only for type done: one emoji or character shown in the box" },
      plan: { type: "string", description: "One short sentence: how often / how much to start with" },
    },
    required: ["name", "type", "plan"],
  },
}];

function cors(origin: string | null) {
  const o = origin && ALLOWED.includes(origin) ? origin : ALLOWED[0];
  return {
    "Access-Control-Allow-Origin": o,
    "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
    "Access-Control-Allow-Methods": "POST, OPTIONS",
    "Vary": "Origin",
  };
}
const json = (b: unknown, s: number, h: Record<string, string>) =>
  new Response(JSON.stringify(b), { status: s, headers: { ...h, "Content-Type": "application/json" } });

Deno.serve(async (req) => {
  const h = cors(req.headers.get("Origin"));
  if (req.method === "OPTIONS") return new Response("ok", { headers: h });
  if (req.method !== "POST") return json({ error: "method" }, 405, h);

  const key = Deno.env.get("ANTHROPIC_API_KEY");
  // Who is asking? (JWT is also verified by the gateway.)
  const url = Deno.env.get("SUPABASE_URL")!;
  const admin = createClient(url, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
  // private health log for the owner dashboard: no user, no message text
  const logCall = async (row: Record<string, unknown>) => { try { await admin.from("ai_calls").insert(row); } catch (_) { /* never block the reply */ } };
  if (!key) { await logCall({ outcome: "not_configured" }); return json({ error: "not_configured", message: "The coach isn't switched on yet." }, 503, h); }
  const token = (req.headers.get("Authorization") || "").replace(/^Bearer\s+/i, "");
  const { data: u } = await admin.auth.getUser(token);
  if (!u?.user) return json({ error: "auth", message: "Please sign in to use the coach." }, 401, h);

  let body: any;
  try { body = await req.json(); } catch { return json({ error: "bad_request" }, 400, h); }
  const raw = Array.isArray(body?.messages) ? body.messages : [];
  const messages = raw.slice(-12)
    .filter((m: any) => (m?.role === "user" || m?.role === "assistant") && typeof m.content === "string" && m.content.trim())
    .map((m: any) => ({ role: m.role, content: m.content.slice(0, 800) }));
  while (messages.length && messages[0].role !== "user") messages.shift();
  if (!messages.length || messages[messages.length - 1].role !== "user") return json({ error: "bad_request" }, 400, h);

  const existing = Array.isArray(body?.activities) ? body.activities.slice(0, 20).map((s: unknown) => String(s).slice(0, 24)) : [];
  const system = SYSTEM + (existing.length ? `\nThe person already tracks: ${existing.join(", ")}. Don't suggest a duplicate.` : "");

  const { data: left, error: qe } = await admin.rpc("ai_take_quota", { p_user: u.user.id, p_limit: DAILY_LIMIT });
  if (qe) { await logCall({ outcome: "server" }); return json({ error: "server" }, 500, h); }
  if (left < 0) { await logCall({ outcome: "limit" }); return json({ error: "limit", message: `You've used today's ${DAILY_LIMIT} coach messages. Come back tomorrow!` }, 429, h); }

  const t0 = Date.now();
  const r = await fetch("https://api.anthropic.com/v1/messages", {
    method: "POST",
    headers: { "x-api-key": key, "anthropic-version": "2023-06-01", "content-type": "application/json" },
    body: JSON.stringify({ model: MODEL, max_tokens: 500, system, tools: TOOLS, messages }),
  });
  if (!r.ok) { console.error("anthropic", r.status, await r.text()); await logCall({ outcome: "upstream", status: r.status, ms: Date.now() - t0 }); return json({ error: "upstream", message: "The coach is busy right now. Try again in a moment." }, 502, h); }
  const out = await r.json();

  let text = "", suggestion: any = null;
  for (const b of out.content || []) {
    if (b.type === "text") text += b.text;
    if (b.type === "tool_use" && b.name === "suggest_activity") suggestion = b.input;
  }
  if (suggestion) {
    const t = ["done", "number", "duration", "time"].includes(suggestion.type) ? suggestion.type : "done";
    suggestion = {
      name: String(suggestion.name || "").slice(0, 24), type: t,
      unit: t === "number" ? String(suggestion.unit || "").slice(0, 8) : "",
      mark: t === "done" ? String(suggestion.mark || "").slice(0, 4) : "",
      plan: String(suggestion.plan || "").slice(0, 200),
    };
    if (!text.trim()) text = "Here's an activity that fits your goal:";
  }
  await logCall({ outcome: "ok", status: 200, ms: Date.now() - t0, in_tok: out.usage?.input_tokens ?? null, out_tok: out.usage?.output_tokens ?? null, suggested: !!suggestion });
  return json({ reply: text.trim(), suggestion, left }, 200, h);
});
