import { createClient } from "@supabase/supabase-js";
import { hashOf, makeCode } from "../dibs-people/shapes.ts";
import { type Ask, endOf, Request_ } from "./shapes.ts";

const env = (name: string) => {
  const value = Deno.env.get(name);
  if (!value) throw new Error(`${name} is not set`);
  return value;
};
const db = createClient(
  env("SUPABASE_URL"),
  JSON.parse(env("SUPABASE_SECRET_KEYS")).default,
);
const revenueCatKey = env("REVENUECAT_SECRET_KEY");
const REVENUECAT = Deno.env.get("REVENUECAT_URL") ??
  "https://api.revenuecat.com/v1";
// The key itself is only with the admin.
const ADMIN = env("ADMIN_KEY_HASH");

const MAX_BODY = 10_000;
// shortcut: one number for everyone, so that codes can't be guessed. Somebody
// who uses it up stops codes for a day, and Plus can still be given by hand.
const TRIES_A_DAY = 2000;

class Refused extends Error {
  constructor(readonly code: string, readonly status: number) {
    super(code);
  }
}

/** The data of a question to the database, or an error with its code only. */
async function get<T>(
  question: PromiseLike<{ data: T; error: { code?: string } | null }>,
): Promise<NonNullable<T>> {
  const { data, error } = await question;
  if (error) throw new Error(`database ${error.code}`);
  return data as NonNullable<T>;
}

async function revenueCat(user: string, path = "", body?: object) {
  const response = await fetch(
    `${REVENUECAT}/subscribers/${encodeURIComponent(user)}${path}`,
    {
      method: body ? "POST" : "GET",
      headers: {
        Authorization: `Bearer ${revenueCatKey}`,
        "Content-Type": "application/json",
      },
      body: body && JSON.stringify(body),
      signal: AbortSignal.timeout(15_000),
    },
  );
  if (!response.ok) {
    await response.body?.cancel();
    throw new Error(`RevenueCat ${response.status}`);
  }
  return { isNew: response.status === 201, customer: await response.json() };
}

/** Adds [days] of Plus. */
async function give(user: string, days: number): Promise<string> {
  const { isNew, customer } = await revenueCat(user);
  // Every phone that has the app is known there already.
  if (isNew) throw new Refused("nobody", 404);
  const end = endOf(customer, days);
  await revenueCat(user, "/entitlements/plus/promotional", {
    end_time_ms: end.getTime(),
  });
  return end.toISOString();
}

async function redeem(code: string, user: string) {
  const free = await get(
    db.rpc("take_people_use", {
      p_person: "",
      p_what: "promo",
      p_limit: TRIES_A_DAY,
    }),
  );
  if (!free) throw new Refused("busy", 429);
  const taken = await get(
    db.rpc("take_promo", { p_code: code, p_user: user }),
  ) as { error: string } | { gift: string; days: number };
  if ("error" in taken) throw new Refused(taken.error, 404);
  let ends_at: string;
  try {
    ends_at = await give(user, taken.days);
  } catch (e) {
    await get(db.from("plus_gifts").delete().eq("id", taken.gift));
    throw e;
  }
  await get(db.from("plus_gifts").update({ ends_at }).eq("id", taken.gift));
  return { ends_at };
}

async function reports() {
  const [reports, waiting, banned] = await Promise.all([
    get(
      db.from("reports").select(
        "id, why, said, made_at, about:people!reports_about_fkey(id, name, banned), recipe:public_recipes(name)",
      ).order("made_at", { ascending: false }).limit(100),
    ),
    get(
      db.from("public_recipes")
        .select("id, recipe, photo, by:people(name)")
        .eq("status", "waiting").order("made_at").limit(50),
    ),
    get(db.from("people").select("id, name").eq("banned", true).limit(500)),
  ]);
  const paths = waiting.flatMap((r) => r.photo ?? []);
  const { data } = paths.length === 0
    ? { data: [] }
    : await db.storage.from("recipes").createSignedUrls(paths, 3600);
  const urls = new Map(data?.map((d) => [d.path, d.signedUrl]));
  return {
    reports,
    waiting: waiting.map((r) => ({
      ...r,
      photo: r.photo && (urls.get(r.photo) ?? null),
    })),
    banned,
  };
}

async function answer(ask: Ask): Promise<object> {
  switch (ask.do) {
    case "redeem":
      return await redeem(ask.code, ask.user);
    case "numbers":
      return await get(db.rpc("admin_numbers"));

    case "codes": {
      const codes = await get(
        db.from("promo_codes").select("*, plus_gifts(count)")
          .order("made_at", { ascending: false }),
      );
      return {
        codes: codes.map(({ plus_gifts, ...c }) => ({
          ...c,
          used: (plus_gifts as { count: number }[])[0].count,
        })),
      };
    }
    case "make": {
      const code = ask.code ?? makeCode();
      const { error } = await db.from("promo_codes").insert({
        code,
        note: ask.note,
        days: ask.days,
        max_uses: ask.uses,
      });
      if (error?.code === "23505") throw new Refused("exists", 409);
      if (error) throw new Error(`database ${error.code}`);
      return { code };
    }
    case "pause":
      await get(
        db.from("promo_codes").update({ paused: ask.paused })
          .eq("code", ask.code),
      );
      return {};

    case "gifts":
      return {
        // shortcut: the last 500 people, add pages when there are more.
        gifts: await get(
          db.from("plus_gifts").select("*, promo_codes(note)")
            .order("made_at", { ascending: false }).limit(500),
        ),
      };
    case "give": {
      const ends_at = await give(ask.user, ask.days);
      await get(
        db.from("plus_gifts")
          .insert({ user_id: ask.user, note: ask.note, ends_at }),
      );
      return { ends_at };
    }
    case "take_back": {
      // What someone paid for stays.
      await revenueCat(ask.user, "/entitlements/plus/revoke_promotionals", {});
      const now = new Date().toISOString();
      await get(
        db.from("plus_gifts").update({ ends_at: now })
          .eq("user_id", ask.user).gt("ends_at", now),
      );
      return {};
    }

    case "limits":
      return { limits: await get(db.from("ai_limits").select("*")) };
    case "limit":
      await get(
        ask.value === null
          ? db.from("ai_limits").delete().eq("name", ask.name)
          : db.from("ai_limits").upsert({ name: ask.name, value: ask.value }),
      );
      return {};

    case "reports":
      return await reports();
    case "ban":
      await get(
        db.from("people").update({ banned: ask.banned }).eq("id", ask.person),
      );
      return {};
    case "recipe":
      await get(
        db.from("public_recipes").update({
          status: ask.up ? "up" : "down",
          made_at: new Date().toISOString(),
        }).eq("id", ask.recipe),
      );
      return {};
  }
}

const refuse = (code: string, status: number) =>
  Response.json({ error: code }, { status });

// No CORS: the page asks through its own address, see admin/vercel.json.
Deno.serve(async (req) => {
  if (req.method !== "POST") return refuse("method", 405);
  const body = await req.text();
  if (body.length > MAX_BODY) return refuse("too_large", 413);
  let json;
  try {
    json = JSON.parse(body);
  } catch {
    return refuse("bad_request", 400);
  }
  // Before anything else is said about the request.
  if (
    json?.do !== "redeem" &&
    await hashOf(req.headers.get("authorization")) !== ADMIN
  ) {
    return refuse("key", 401);
  }
  const ask = Request_.safeParse(json);
  if (!ask.success) {
    return refuse(String(ask.error.issues[0].path[0] ?? "bad_request"), 400);
  }
  try {
    return Response.json(await answer(ask.data));
  } catch (e) {
    if (e instanceof Refused) return refuse(e.code, e.status);
    console.error(ask.data.do, e instanceof Error ? e.message : "error");
    return refuse("failed", 502);
  }
});
