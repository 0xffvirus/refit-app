// Tries the function on a local database, with a stand-in for RevenueCat:
//   supabase start
//   deno run -A supabase/functions/dibs-admin/check.ts <secret key it printed>
import { assertEquals } from "@std/assert";
import { createClient } from "@supabase/supabase-js";
import { hashOf } from "../dibs-people/shapes.ts";

const [secret] = Deno.args;
const url = "http://127.0.0.1:54321";
const db = createClient(url, secret);
const key = "k".repeat(43);
const user = () => `$RCAnonymousID:${crypto.randomUUID().replaceAll("-", "")}`;

const ends = new Map<string, number>(); // the customers, and until when
let broken = false;
const revenueCat = Deno.serve({ port: 8788, onListen() {} }, async (req) => {
  const [, , , id, , , what] = decodeURIComponent(new URL(req.url).pathname)
    .split("/");
  if (broken && req.method === "POST") return new Response("", { status: 500 });
  const isNew = !ends.has(id);
  if (isNew) ends.set(id, 0);
  if (what === "promotional") ends.set(id, (await req.json()).end_time_ms);
  if (what === "revoke_promotionals") ends.set(id, 0);
  const end = ends.get(id)!;
  return Response.json({
    subscriber: {
      entitlements: end ? { plus: { expires_date: new Date(end) } } : {},
    },
  }, { status: isNew || what === "promotional" ? 201 : 200 });
});
const server = new Deno.Command(Deno.execPath(), {
  args: ["run", "-A", new URL("index.ts", import.meta.url).pathname],
  env: {
    SUPABASE_URL: url,
    SUPABASE_SECRET_KEYS: JSON.stringify({ default: secret }),
    REVENUECAT_SECRET_KEY: "x",
    REVENUECAT_URL: "http://127.0.0.1:8788/v1",
    ADMIN_KEY_HASH: (await hashOf(`Bearer ${key}`))!,
  },
}).spawn();

const ask = async (body: object, with_ = key) => {
  const response = await fetch("http://127.0.0.1:8000", {
    method: "POST",
    headers: { Authorization: `Bearer ${with_}` },
    body: JSON.stringify(body),
  });
  return { status: response.status, ...await response.json() };
};
const redeem = (code: string, user: string) =>
  ask({ do: "redeem", code, user }, "");
const inDays = (date: string) =>
  Math.round((Date.parse(date) - Date.now()) / 86_400_000);

try {
  while (
    await fetch("http://127.0.0.1:8000").then((r) => r.text(), () => 0) === 0
  ) {
    await new Promise((r) => setTimeout(r, 100));
  }

  // Everything but `redeem` is only for the admin.
  for (
    const what of [
      "numbers",
      "codes",
      "make",
      "gifts",
      "give",
      "limits",
      "reports",
      "ban",
    ]
  ) {
    assertEquals((await ask({ do: what }, "x".repeat(43))).status, 401, what);
    assertEquals((await ask({ do: what }, "")).status, 401, what);
  }

  const made = await ask({ do: "make", note: "Friends", days: 30, uses: 2 });
  const code: string = made.code;
  assertEquals(
    (await ask({ do: "make", code, note: "", days: 1, uses: 1 })).error,
    "exists",
  );

  // Ten at once, for two uses.
  const people = Array.from({ length: 10 }, user);
  for (const p of people) ends.set(p, 0);
  const answers = await Promise.all(people.map((p) => redeem(code, p)));
  assertEquals(answers.filter((a) => a.status === 200).length, 2);
  assertEquals(answers.filter((a) => a.error === "full").length, 8);
  const lucky = people[answers.findIndex((a) => a.status === 200)];
  assertEquals(inDays(new Date(ends.get(lucky)!).toISOString()), 30);
  assertEquals((await redeem(code, lucky)).error, "used");

  const open = (await ask({ do: "make", note: "", days: 10, uses: 50 })).code;
  // A second code adds to the first.
  assertEquals(inDays((await redeem(open.toLowerCase(), lucky)).ends_at), 40);
  // A mistyped ID, and a RevenueCat that is down, use nothing up.
  assertEquals((await redeem(open, user())).error, "nobody");
  assertEquals((await redeem(open, "someone")).error, "user");
  const other = user();
  ends.set(other, 0);
  broken = true;
  assertEquals((await redeem(open, other)).status, 502);
  broken = false;
  const used = async () =>
    (await ask({ do: "codes" })).codes.find((c: { code: string }) =>
      c.code === open
    ).used;
  assertEquals(await used(), 1);
  await ask({ do: "pause", code: open, paused: true });
  assertEquals((await redeem(open, other)).error, "gone");
  assertEquals((await redeem("NOTHERE", other)).error, "gone");

  // By hand, and taken back.
  const friend = user();
  ends.set(friend, 0);
  assertEquals(
    (await ask({ do: "give", user: friend, note: "Ali", days: 36500 })).status,
    200,
  );
  await ask({ do: "take_back", user: friend });
  assertEquals(ends.get(friend), 0);
  const gift = (await ask({ do: "gifts" })).gifts
    .find((g: { user_id: string }) => g.user_id === friend);
  assertEquals(inDays(gift.ends_at), 0);

  // The limits reach the function that counts AI uses.
  const take = async (p_plus: boolean) =>
    (await db.rpc("take_ai_use", {
      p_user: friend,
      p_plus,
      p_limit: 1,
      p_free_daily: 100,
    })).data;
  assertEquals([await take(true), await take(true)], ["ok", "limit"]);
  await ask({ do: "limit", name: "plus_daily", value: 2 });
  assertEquals([await take(true), await take(true)], ["ok", "limit"]);
  await ask({ do: "limit", name: "free_daily_total", value: 0 });
  assertEquals(await take(false), "busy");
  await ask({ do: "limit", name: "plus_daily", value: null });
  await ask({ do: "limit", name: "free_daily_total", value: null });
  assertEquals((await ask({ do: "limits" })).limits, []);
  assertEquals(await take(false), "ok");

  // A report, a ban and a recipe that waits.
  const person = async (name: string) =>
    (await db.from("people").insert({ name, key_hash: crypto.randomUUID() })
      .select("id").single()).data!.id;
  const [a, b] = [await person("A"), await person("B")];
  await db.from("public_recipes").insert({
    author: b,
    source: "1",
    name: "Soup",
    recipe: { name: "Soup" },
  });
  await db.from("reports").insert({
    reporter: a,
    about: b,
    why: "rude",
    said: [],
  });
  await ask({ do: "ban", person: b, banned: true });
  const seen = await ask({ do: "reports" });
  const report = seen.reports.find((r: { about: { id: string } }) =>
    r.about.id === b
  );
  assertEquals(report.about, { id: b, name: "B", banned: true });
  const waits = seen.waiting.find((w: { by: { name: string } }) =>
    w.by.name === "B"
  );
  await ask({ do: "recipe", recipe: waits.id, up: true });
  const { data } = await db.from("public_recipes").select("status").eq(
    "id",
    waits.id,
  ).single();
  assertEquals(data!.status, "up");
  await db.from("people").delete().in("id", [a, b]);

  assertEquals((await ask({ do: "numbers" })).plus_today, 2);
  console.log("all good");
} finally {
  server.kill();
  await server.status;
  await revenueCat.shutdown();
  await db.from("plus_gifts").delete().neq("user_id", "");
  await db.from("promo_codes").delete().neq("code", "");
  await db.from("ai_plus_days").delete().neq("user_id", "");
}
