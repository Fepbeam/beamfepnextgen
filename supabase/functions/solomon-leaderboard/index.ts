import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const cors = {
  "Access-Control-Allow-Origin": Deno.env.get("ALLOWED_ORIGIN") || "https://fepbeam.github.io",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
  "Vary": "Origin"
};

const json = (data: unknown, status = 200) =>
  new Response(JSON.stringify(data), {
    status,
    headers: { ...cors, "Content-Type": "application/json", "Cache-Control": "no-store" }
  });

const url = Deno.env.get("SUPABASE_URL")!;
const anon = Deno.env.get("SUPABASE_ANON_KEY")!;
const service = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const admin = createClient(url, service, { auth: { persistSession: false } });
const authClient = createClient(url, anon, { auth: { persistSession: false } });

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "GET" && req.method !== "POST") return json({ error: "ระบบจัดอันดับรองรับ GET และ POST" }, 405);

  try {
    const token = req.headers.get("authorization")?.replace(/^Bearer\s+/i, "");
    let userId: string | null = null;

    if (token) {
      const { data, error } = await authClient.auth.getUser(token);
      if (error || !data.user) return json({ error: "เซสชันหมดอายุ กรุณาเข้าสู่ระบบใหม่" }, 401);
      userId = data.user.id;
    }

    const requestUrl = new URL(req.url);
    let body: Record<string, unknown> = {};
    if (req.method === "POST") {
      try { body = await req.json(); } catch { return json({ error: "ข้อมูลคำขอไม่ถูกต้อง" }, 400); }
    }
    const requestedPeriod = requestUrl.searchParams.get("period") || body.period;
    const period = requestedPeriod === "weekly" ? "weekly" : "alltime";

    const { data, error } = await admin.rpc("get_solomon_xp_leaderboard", {
      p_period: period,
      p_user_id: userId
    });

    if (error) {
      console.error("Leaderboard RPC failed", error);
      return json({ error: "โหลดอันดับไม่สำเร็จ กรุณาตรวจสอบฐานข้อมูล", code: error.code || "LEADERBOARD_QUERY_FAILED" }, 500);
    }

    return json({
      period,
      entries: Array.isArray(data?.entries) ? data.entries : [],
      me: data?.me ?? null,
      totalPlayers: Number(data?.totalPlayers || 0),
      updatedAt: data?.updatedAt || new Date().toISOString()
    });
  } catch (error) {
    console.error("Leaderboard function error", error);
    return json({ error: "ระบบจัดอันดับขัดข้องชั่วคราว" }, 500);
  }
});
