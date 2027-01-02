// Plays a coach, somebody they help and a stranger against the real server,
// and takes all three off it again:
//   deno run --allow-net check.ts https://<project>.supabase.co/functions/v1/dibs-people
import { assertEquals } from "@std/assert";

const url = Deno.args[0];
const person = () => {
  const key = btoa(
    String.fromCharCode(...crypto.getRandomValues(new Uint8Array(32))),
  ).replace(/\+/g, "-").replace(/\//g, "_").replace(/=/g, "");
  return async (ask: object) => {
    const response = await fetch(url, {
      method: "POST",
      headers: { Authorization: `Bearer ${key}` },
      body: JSON.stringify(ask),
    });
    return { status: response.status, ...await response.json() };
  };
};
const coach = person(), sara = person(), stranger = person();
const day = {
  day: "2027-01-02",
  water: { ml: 1500, goal: 2500 },
  weight: 62.5,
  habits: [{ name: "Reading", done: true }],
};
const recipe = {
  language: "en",
  name: "Check soup",
  portions: 2,
  minutes: 20,
  ingredients: [{
    name: "Lentils",
    amount: 200,
    unit: "g",
    key: null,
    calories: 700,
    protein: 50,
    carbs: 120,
    fat: 2,
  }],
  steps: [{ text: "Cook it.", minutes: 20 }],
};
const dot =
  "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==";

try {
  assertEquals((await coach({ do: "mine" })).error, "nobody");
  for (
    const [who, name] of [[coach, "Coach"], [sara, "Sara"], [
      stranger,
      "Stranger",
    ]] as const
  ) assertEquals((await who({ do: "name", name })).name, name);

  // Connecting.
  const old = await coach({ do: "code" });
  const { code } = await coach({ do: "code" });
  assertEquals((await sara({ do: "find", code: old.code })).error, "gone");
  assertEquals((await sara({ do: "find", code })).name, "Coach");
  assertEquals((await coach({ do: "find", code })).error, "gone");
  const connected = await sara({
    do: "connect",
    code,
    sees: ["water", "habits"],
  });
  const link = connected.coach.link;
  assertEquals(connected.coach.name, "Coach");
  // A code works once.
  assertEquals(
    (await stranger({ do: "connect", code, sees: [] })).error,
    "gone",
  );

  // A second person belongs to Plus.
  assertEquals((await coach({ do: "code" })).error, "plus");

  // Only what is shared arrives, and only at the coach.
  await sara({ do: "mine", days: [day] });
  const { weight: _, ...shared } = day;
  const seen = await coach({ do: "look", link });
  assertEquals(seen.days, [shared]);
  assertEquals((await stranger({ do: "look", link })).error, "gone");
  await sara({ do: "share", sees: ["water"] });
  assertEquals((await coach({ do: "look", link })).days, [
    { day: day.day, water: day.water },
  ]);

  // Words and goals.
  const note = { kind: "note", body: { text: "Well done" } };
  await coach({ do: "note", link, note });
  const goal = { kind: "goal", body: { goal: "water", amount: 3000 } };
  const { id } = await coach({ do: "note", link, note: goal });
  assertEquals((await sara({ do: "note", link, note: goal })).status, 400);
  assertEquals((await stranger({ do: "note", link, note })).status, 404);
  assertEquals(
    (await stranger({ do: "answer", note: id, state: "yes" })).status,
    404,
  );
  assertEquals(
    (await coach({ do: "answer", note: id, state: "yes" })).status,
    404,
  );
  assertEquals(
    (await sara({ do: "answer", note: id, state: "yes" })).status,
    200,
  );
  const mine = await sara({ do: "mine" });
  assertEquals(mine.coach.notes.length, 2);
  assertEquals(mine.coach.notes[0].state, "yes");
  assertEquals(mine.coach.notes[0].seen, false);
  assertEquals(mine.coach.looked_at != null, true);
  await sara({ do: "look", link });
  assertEquals((await sara({ do: "mine" })).coach.notes[0].seen, true);
  await sara({ do: "note", link, note });
  assertEquals((await coach({ do: "mine" })).people[0].unread, 1);

  // A recipe waits, and only its author knows of it.
  const posted = { do: "post", source: "r1", recipe, photo: dot };
  assertEquals((await sara(posted)).status, 200);
  assertEquals((await sara(posted)).status, 200);
  assertEquals((await sara({ ...posted, photo: btoa("no") })).status, 400);
  const own = (await sara({ do: "mine" })).recipes;
  assertEquals(own.length, 1);
  assertEquals(own[0].status, "waiting");
  const browse = { do: "browse", language: "en", search: "check soup" };
  assertEquals((await stranger(browse)).recipes, []);
  assertEquals((await person()(browse)).recipes, []);

  // A report ends it, and there is no way back in.
  await sara({ do: "report", link, why: "rude" });
  assertEquals((await sara({ do: "mine" })).coach, null);
  assertEquals((await coach({ do: "mine" })).people, []);
  const again = await coach({ do: "code" });
  assertEquals(
    (await sara({ do: "connect", code: again.code, sees: [] })).error,
    "gone",
  );

  // Counting needs no account, twice is once, and it can be taken back.
  const counted = person();
  const count = {
    do: "count",
    day: new Date().toISOString().slice(0, 10),
    counts: { app: 1 },
    version: "0.0.0",
    language: "en",
  };
  assertEquals((await counted(count)).status, 200);
  assertEquals((await counted({ ...count, counts: { app: 2 } })).status, 200);
  assertEquals((await counted({ do: "mine" })).error, "nobody");
  assertEquals((await counted({ do: "forget" })).status, 200);

  // A program needs no account either. It keeps its code until it is reported.
  const giver = person(), friend = person();
  const program = {
    name: "Check",
    split: "own",
    kit: "gym",
    days: Array(7).fill("Push A"),
    lists: { "Push A": [{ exercise: "squat", sets: 3, reps: 8, rest: 90 }] },
  };
  const give = (source: string, name = "Check") =>
    giver({ do: "give_program", source, program: { ...program, name } });
  try {
    const first = (await give("p1")).code;
    assertEquals((await give("p1", "Changed")).code, first);
    const got = await friend({ do: "get_program", code: first });
    assertEquals(got.program, { ...program, name: "Changed" });
    const bad = (await give("p2")).code;
    await friend({ do: "report_program", code: bad, why: "spam" });
    assertEquals(
      (await friend({ do: "get_program", code: bad })).error,
      "gone",
    );
    assertEquals((await give("p2")).error, "gone");
    await giver({ do: "forget" });
    assertEquals(
      (await friend({ do: "get_program", code: first })).error,
      "gone",
    );
  } finally {
    await giver({ do: "forget" });
  }
  console.log("All fine");
} finally {
  for (const who of [coach, sara, stranger]) {
    assertEquals((await who({ do: "leave" })).status, 200);
    assertEquals((await who({ do: "mine" })).error, "nobody");
  }
}
