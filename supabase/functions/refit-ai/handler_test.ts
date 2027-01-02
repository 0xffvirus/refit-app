import { assertEquals, assertThrows } from "@std/assert";
import {
  cleanMeal,
  cleanProgram,
  cleanTold,
  type Dependencies,
  handle,
  hasPlus,
  type Heard,
  Meal,
  readAnswer,
  type Told,
} from "./handler.ts";

const user = `$RCAnonymousID:${"a".repeat(32)}`;
const meal = { kind: "meal", user, language: "ar", text: "كبسة" };

const tell = {
  kind: "tell",
  user,
  language: "en",
  text: "I drank a glass",
  habits: ["Read"],
  exercises: ["squat"],
  pounds: false,
};
const told = (items: Partial<Heard["items"][0]>[] = []): Heard => ({
  items: items.map((item) => ({
    kind: "water",
    quote: "",
    amount: 200,
    kcal: 0,
    load: 0,
    which: "",
    reps: 0,
    sets: 0,
    protein: 0,
    carbs: 0,
    fat: 0,
    ...item,
  })),
  question: null,
  answer: "none",
  missed: "",
});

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
      giveBack: (_, plus) => {
        calls.push(plus ? "give back plus" : "give back");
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
      { ...tell, text: "" },
      { ...tell, habits: Array(41).fill("Read") },
      { ...tell, exercises: undefined },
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

Deno.test("a subscriber gets back a use of the day", async () => {
  const { calls } = await send(meal, {
    isSubscriber: () => Promise.resolve(true),
    ask: () => Promise.reject(new Error("overloaded")),
  });
  assertEquals(calls, ["take plus", "give back plus"]);
});

Deno.test("reads only a whole answer in the right shape", () => {
  const answer = {
    found: true,
    name: "Kabsa",
    calories: 700,
    protein: 30,
    carbs: 90,
    fat: 20,
  };
  const completion = (content: string, finish_reason = "stop") => ({
    choices: [{ finish_reason, message: { role: "assistant", content } }],
  });
  assertEquals(readAnswer(completion(JSON.stringify(answer)), Meal), answer);
  for (
    const bad of [
      completion(JSON.stringify(answer), "length"),
      completion('{"found": tr'),
      completion(JSON.stringify({ ...answer, calories: "a lot" })),
      completion("null"),
      { error: "busy" },
      null,
    ]
  ) {
    const error = assertThrows(() => readAnswer(bad, Meal), Error);
    assertEquals(error.message.includes("Kabsa"), false);
  }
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

Deno.test("a sentence nothing came out of is not counted", async () => {
  const say = async (answer: Told) => {
    const { status, calls } = await send(tell, {
      ask: () => Promise.resolve(answer),
    });
    return [status, calls];
  };
  assertEquals(await say(told([{}])), [200, ["take free"]]);
  assertEquals(await say({ ...told(), answer: "week" }), [200, ["take free"]]);
  assertEquals(await say(told()), [200, ["take free", "give back"]]);
});

Deno.test("keeps only what can be logged", () => {
  const kept = (...items: Partial<Heard["items"][0]>[]) =>
    cleanTold(told(items), tell).items.map((i) => [i.kind, i.amount]);
  assertEquals(
    kept(
      { amount: 200.4 },
      { amount: 90000 },
      { kind: "habit", which: "Read", amount: 0 },
      { kind: "habit", which: "Something else" },
      { kind: "set", which: "squat", load: 82.5, reps: 5 },
      { kind: "set", which: "squat", load: 80, reps: 0 },
      { kind: "set", which: "flying", load: 80, reps: 5 },
      { kind: "food", which: " ", kcal: 300 },
      { kind: "weight", load: 8 },
      { kind: "sleep", amount: 7.5 },
      { kind: "mood", amount: 6 },
    ),
    [["water", 200], ["habit", 0], ["set", 82.5], ["sleep", 7.5]],
  );
  assertEquals(kept(...Array(12).fill({})).length, 8);
  const missed = (missed: string) =>
    cleanTold({ ...told(), missed }, tell).missed;
  assertEquals(missed("tomorrow I'll run"), "tomorrow I'll run");
  assertEquals(missed('}]} ```json {"items": []}'), tell.text);
  assertEquals(
    cleanTold(told([{}, { amount: 0, quote: "some water" }]), tell).missed,
    "some water",
  );
});

Deno.test("weights become kg, and food is its calories", () => {
  const heard = (pounds: boolean, ...items: Partial<Heard["items"][0]>[]) =>
    cleanTold(told(items), { ...tell, pounds }).items
      .map((i) => [i.which, i.amount]);
  const set = { kind: "set", which: "squat", load: 135, reps: 8 } as const;
  assertEquals(
    heard(
      true,
      set,
      { ...set, quote: "squat 135 lbs" },
      { ...set, quote: "سكوات ١٣٥ كيلو" },
      { ...set, quote: "squat 135k", which: "Squat", kind: "weight" },
    ),
    [["squat", 61.23], ["squat", 61.23], ["squat", 135], ["squat", 135]],
  );
  assertEquals(
    heard(
      false,
      set,
      { kind: "weight", load: 180, quote: "180 pounds" },
      { kind: "weight", amount: 82.5 },
      { ...set, load: 0, amount: 3, sets: 3 },
      { kind: "food", which: "none", quote: "3 dates", amount: 3, kcal: 70 },
    ),
    [["squat", 135], ["", 81.6], ["", 82.5], ["squat", 0], ["3 dates", 70]],
  );
  const bench = cleanTold(
    told([{ ...set, which: "Bench press", kind: "weight" }]),
    { ...tell, exercises: ["bench_press"] },
  ).items[0];
  assertEquals([bench.kind, bench.which], ["set", "bench_press"]);
  // What only the server needs does not reach the app.
  const [item] = cleanTold(told([{}]), tell).items;
  assertEquals(["kcal" in item, "load" in item], [false, false]);
});

Deno.test("a question without answers is no question", () => {
  const ask = (options: { label: string; say: string }[]) =>
    cleanTold({ ...told(), question: { text: "How much?", options } }, tell)
      .question;
  assertEquals(ask([{ label: "", say: "x" }]), null);
  assertEquals(ask([{ label: "A glass", say: "I drank a glass" }])?.options, [
    { label: "A glass", say: "I drank a glass" },
  ]);
});

Deno.test("keeps the days of a program that have something in them", async () => {
  const exercise = {
    name: " Squat ",
    tool: "barbell" as const,
    sets: 99,
    reps: -1,
    seconds: 0,
    rest: 90.4,
    superset: false,
  };
  const day = { name: "Legs (Monday)", exercises: [exercise] };
  assertEquals(
    cleanProgram({
      name: "x".repeat(50),
      days: [{ ...day, exercises: [{ ...exercise, name: " " }] }, day],
    }),
    {
      name: "x".repeat(40),
      days: [{
        name: "Legs",
        weekday: 1,
        exercises: [{
          name: "Squat (barbell)",
          sets: 20,
          reps: 0,
          seconds: 0,
          rest: 90,
          superset: false,
        }],
      }],
    },
  );
  for (
    const [heading, name, weekday] of [
      ["يوم الأحد: أرجل", "أرجل", 0],
      ["السبت: صدر وتراي", "صدر وتراي", 6],
      ["Tues - Push A", "Push A", 2],
      ["Wed", "Wed", 3],
      ["Day 1 - Block A", "Day 1 - Block A", null],
      ["Monster legs", "Monster legs", null],
    ] as const
  ) {
    const { days } = cleanProgram({
      name: "",
      days: [{ ...day, name: heading }],
    });
    assertEquals([days[0].name, days[0].weekday], [name, weekday]);
  }

  const { days: [{ exercises }] } = cleanProgram({
    name: "",
    days: [{
      name: "Legs",
      exercises: [
        { ...exercise, name: "رفعة الفارس" },
        { ...exercise, name: "Plank", tool: "bodyweight", rest: 0 },
      ],
    }],
  });
  assertEquals(exercises.map((e) => e.name), ["رفعة الفارس", "Plank"]);
  assertEquals(exercises[1].rest, -1);

  const program = { kind: "program", user, language: "en", images: ["aGk="] };
  const found = { ask: () => Promise.resolve({ name: "", days: [day] }) };
  assertEquals((await send(program, found)).calls, ["take free"]);
  // Nothing in the picture is not a use.
  const nothing = { ask: () => Promise.resolve({ name: "", days: [] }) };
  assertEquals((await send(program, nothing)).calls, [
    "take free",
    "give back",
  ]);
  for (const images of [[], Array(5).fill("aGk="), ["<svg>"]]) {
    assertEquals((await send({ ...program, images })).status, 400);
  }
});
