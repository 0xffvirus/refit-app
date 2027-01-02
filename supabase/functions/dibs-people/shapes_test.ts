import { assertEquals } from "@std/assert";
import { hashOf, makeCode, onlyShared, readPng, Request_ } from "./shapes.ts";

const ok = (ask: unknown) => Request_.safeParse(ask).success;
const id = "6f1f0c1e-8a3e-4b0e-9f0e-0a3c1a2b3c4d";

Deno.test("a code can come with the ID of who has Plus", () => {
  assertEquals(ok({ do: "code" }), true);
  assertEquals(ok({ do: "code", plus: "$RCAnonymousID:1" }), true);
  assertEquals(ok({ do: "code", plus: "" }), false);
  assertEquals(ok({ do: "code", plus: "x".repeat(201) }), false);
});

Deno.test("shares only what was agreed to", () => {
  const day = {
    day: "2027-01-02",
    water: { ml: 500, goal: 2000 },
    weight: 80,
  };
  assertEquals(onlyShared([day], ["water"]), [
    { day: "2027-01-02", water: { ml: 500, goal: 2000 } },
  ]);
  assertEquals(onlyShared([day], []), [{ day: "2027-01-02" }]);
});

Deno.test("codes can be read back in", () => {
  for (let i = 0; i < 200; i++) {
    assertEquals(ok({ do: "find", code: makeCode() }), true);
  }
  assertEquals(ok({ do: "find", code: "ABC1O0" }), false);
});

Deno.test("only a whole key is a key", async () => {
  const key = "a".repeat(43);
  assertEquals((await hashOf(`Bearer ${key}`))?.length, 64);
  for (const bad of [null, "", key, `Bearer ${key}a`, "Bearer short"]) {
    assertEquals(await hashOf(bad), null);
  }
});

Deno.test("a photo is a PNG", () => {
  const png = [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 1];
  assertEquals(readPng(btoa(String.fromCharCode(...png)))?.length, 9);
  assertEquals(readPng(btoa("<svg onload=alert(1)>")), null);
});

Deno.test("refuses what is out of bounds", () => {
  assertEquals(ok({ do: "name", name: "  Sara " }), true);
  assertEquals(ok({ do: "name", name: "  " }), false);
  assertEquals(ok({ do: "name", name: "x".repeat(41) }), false);
  assertEquals(ok({ do: "share", sees: ["photos"] }), false);
  assertEquals(ok({ do: "report", why: "spam", link: id }), true);
  assertEquals(ok({ do: "report", why: "spam" }), false);
  assertEquals(ok({ do: "report", why: "spam", link: id, recipe: id }), false);
  const goal = (amount: number) => ({
    do: "note",
    link: id,
    note: { kind: "goal", body: { goal: "water", amount } },
  });
  assertEquals(ok(goal(2500)), true);
  assertEquals(ok(goal(0)), false);
});

Deno.test("counts the parts of the app and nothing else", () => {
  const today = new Date().toISOString().slice(0, 10);
  const count = {
    do: "count",
    day: today,
    counts: { app: 2, recipes: 1 },
    version: "2.0.0",
    language: "ar",
  };
  assertEquals(ok(count), true);
  assertEquals(ok({ do: "forget" }), true);
  for (
    const bad of [
      { counts: { fasting: 1 } },
      { counts: { app: "Sara" } },
      { counts: { app: 0 } },
      { day: "2020-01-01" },
      { day: "2099-01-01" },
      { version: "Sara" },
      { language: "fr" },
    ]
  ) {
    assertEquals(ok({ ...count, ...bad }), false);
  }
});
