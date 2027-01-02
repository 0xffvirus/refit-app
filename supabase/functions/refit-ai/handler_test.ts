import { assertEquals } from "@std/assert";
import { cleanMeal, type Dependencies, handle, hasPlus } from "./handler.ts";

const user = `$RCAnonymousID:${"a".repeat(32)}`;
const meal = { kind: "meal", user, language: "ar", text: "كبسة" };

async function send(body: unknown, deps: Partial<Dependencies> = {}) {
  const calls: string[] = [];
  const response = await handle(
    new Request("http://x", { method: "POST", body: JSON.stringify(body) }),
    {
      isSubscriber: () => Promise.resolve(false),
      take: (_, plus) => {
        calls.push(plus ? "take plus" : "take free");
        return Promise.resolve("ok");
      },
      giveBack: () => {
        calls.push("give back");
        return Promise.resolve();
      },
      ask: () => {
        calls.push("ask");
        return Promise.resolve({ found: true });
      },
      ...deps,
    },
  );
  return { status: response.status, body: await response.json(), calls };
}

Deno.test("answers and counts one use", async () => {
  assertEquals((await send(meal)).calls, ["take free", "ask"]);
  const plus = { isSubscriber: () => Promise.resolve(true) };
  assertEquals(await send(meal, plus), {
    status: 200,
    body: { found: true },
    calls: ["take plus", "ask"],
  });
});

Deno.test("spends nothing on bad requests", async () => {
  for (
    const bad of [
      null,
      { ...meal, user: "someone" },
      { ...meal, text: " " },
      { ...meal, text: "x".repeat(501) },
      { ...meal, image: "<svg>" },
      { ...meal, language: "fr" },
      { kind: "week", user, language: "en", numbers: { a: "x".repeat(81) } },
    ]
  ) {
    const { status, calls } = await send(bad);
    assertEquals([status, calls], [400, []]);
  }
  const { status, calls } = await send({ ...meal, image: "A".repeat(4e6) });
  assertEquals([status, calls], [413, []]);
});

Deno.test("stops at the limit", async () => {
  const { status, body, calls } = await send(meal, {
    take: () => Promise.resolve("limit"),
  });
  assertEquals([status, body, calls], [429, { error: "limit" }, []]);
});

Deno.test("a failure on our side is not counted", async () => {
  for (
    const ask of [
      () => Promise.reject(new Error("overloaded")),
      () => Promise.resolve(null),
    ]
  ) {
    const { status, calls } = await send(meal, { ask });
    assertEquals([status, calls], [502, ["take free", "give back"]]);
  }
  const { status, calls } = await send(meal, {
    isSubscriber: () => Promise.reject(new Error("down")),
  });
  assertEquals([status, calls], [502, []]);
});

Deno.test("reads the entitlement", () => {
  const now = new Date("2027-01-15T00:00:00Z");
  const plus = (expires_date: string | null, grace: string | null = null) =>
    hasPlus({
      subscriber: {
        entitlements: {
          plus: { expires_date, grace_period_expires_date: grace },
        },
      },
    }, now);
  assertEquals(plus("2027-02-01T00:00:00Z"), true);
  assertEquals(plus("2027-01-01T00:00:00Z"), false);
  assertEquals(plus("2027-01-01T00:00:00Z", "2027-01-20T00:00:00Z"), true);
  assertEquals(plus(null), true);
  assertEquals(hasPlus({ subscriber: { entitlements: {} } }, now), false);
  assertEquals(hasPlus(null, now), false);
});

Deno.test("keeps estimates believable", () => {
  assertEquals(
    cleanMeal({
      found: true,
      name: " Kabsa ",
      calories: 700.4,
      protein: -3,
      carbs: 1e9,
      fat: 20,
    }),
    {
      found: true,
      name: "Kabsa",
      calories: 700,
      protein: 0,
      carbs: 1000,
      fat: 20,
    },
  );
});
