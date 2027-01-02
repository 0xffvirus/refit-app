import { z } from "zod";

export const SHARES = [
  "food",
  "water",
  "workouts",
  "habits",
  "weight",
] as const;

const words = (max: number) => z.string().trim().min(1).max(max);
const amount = z.number().min(0).max(1_000_000);
const id = z.uuid();
const code = z.string().regex(/^[A-HJ-NP-Z2-9]{6}$/);

/** One day, in kcal, ml and kg. What is missing is not shared. */
const Day = z.object({
  day: z.iso.date(),
  food: z.object({ kcal: amount, goal: amount }).optional(),
  water: z.object({ ml: amount, goal: amount }).optional(),
  workouts: z.array(z.object({
    exercise: words(60),
    weight: amount,
    reps: amount,
    sets: amount,
  })).max(40).optional(),
  habits: z.array(z.object({ name: words(120), done: z.boolean() })).max(40)
    .optional(),
  weight: amount.optional(),
});
const Sees = z.array(z.enum(SHARES)).max(SHARES.length);

const Program = z.object({
  name: z.string().trim().max(40).default(""),
  split: words(20),
  kit: words(20),
  // One that came from elsewhere has days with names of their own.
  days: z.array(words(40)).length(7),
  lists: z.record(
    words(40),
    z.array(z.object({
      exercise: words(60),
      sets: z.int().min(1).max(20),
      reps: z.int().min(1).max(3600),
      rest: z.int().min(0).max(3600),
      linked: z.boolean().optional(),
    })).max(20),
  ).refine((lists) => Object.keys(lists).length <= 12),
});

export const Recipe = z.object({
  language: z.enum(["ar", "en"]),
  name: words(120),
  portions: z.int().min(1).max(50),
  minutes: z.int().min(0).max(5000),
  ingredients: z.array(z.object({
    name: words(120),
    amount: amount.nullable(),
    unit: z.string().max(10),
    key: z.string().max(40).nullable(),
    calories: amount,
    protein: amount,
    carbs: amount,
    fat: amount,
  })).min(1).max(80),
  steps: z.array(z.object({
    text: words(2000),
    minutes: z.int().min(0).max(5000),
  })).max(60),
});

const Why = z.enum(["rude", "unsafe", "spam", "other"]);

/** The parts of the app that are counted, the same as `Used` in the app.
 * Nothing that says something about a faith or about health: no fasting,
 * prayer, mood, sleep, weight or body. */
const Used = z.enum([
  "app",
  "food",
  "workout",
  "progress",
  "addWater",
  "addFood",
  "addHabit",
  "addWorkout",
  "tell",
  "meal",
  "letter",
  "recipes",
  "coach",
  "place",
  "plus",
  "backup",
]);

/** The last week, and tomorrow for who is ahead of this clock. */
function isRecent(day: string): boolean {
  const days = (Date.now() - Date.parse(day)) / 86_400_000;
  return days > -2 && days < 9;
}

export const Request_ = z.discriminatedUnion("do", [
  // The name coaches, the people they help and readers of a recipe see.
  z.object({ do: z.literal("name"), name: words(40) }),
  // Everything of this person. Sends the last days along when it has a coach.
  z.object({ do: z.literal("mine"), days: z.array(Day).max(7).optional() }),

  // With the ID RevenueCat gave the phone, from who has Plus.
  z.object({ do: z.literal("code"), plus: words(200).optional() }),
  z.object({ do: z.literal("find"), code }),
  z.object({ do: z.literal("connect"), code, sees: Sees }),
  z.object({ do: z.literal("share"), sees: Sees }),
  z.object({ do: z.literal("stop"), link: id }),
  z.object({ do: z.literal("look"), link: id }),
  z.object({
    do: z.literal("note"),
    link: id,
    note: z.discriminatedUnion("kind", [
      z.object({
        kind: z.literal("note"),
        body: z.object({ text: words(300) }),
      }),
      z.object({
        kind: z.literal("goal"),
        body: z.object({
          goal: z.enum(["water", "calories", "protein", "steps"]),
          amount: z.number().min(1).max(100_000),
        }),
      }),
      z.object({ kind: z.literal("program"), body: Program }),
    ]),
  }),
  z.object({
    do: z.literal("answer"),
    note: id,
    state: z.enum(["yes", "no"]).nullable(),
  }),

  z.object({
    do: z.literal("browse"),
    language: z.enum(["ar", "en"]),
    search: z.string().trim().max(60).default(""),
    before: z.iso.datetime({ offset: true }).optional(),
  }),
  z.object({
    do: z.literal("post"),
    source: words(60),
    recipe: Recipe,
    photo: z.base64().max(2_600_000).optional(),
  }),
  z.object({ do: z.literal("unpost"), source: words(60) }),
  z.object({
    do: z.literal("report"),
    why: Why,
    recipe: id.optional(),
    link: id.optional(),
  }).refine((r) => (r.recipe == null) !== (r.link == null)),
  // Nothing of whoever wrote this recipe is shown any more.
  z.object({ do: z.literal("block"), recipe: id }),

  z.object({ do: z.literal("leave") }),

  // Programs come with a key that is only for them, and need no name.
  z.object({
    do: z.literal("give_program"),
    source: words(60),
    program: Program,
  }),
  z.object({ do: z.literal("get_program"), code }),
  z.object({ do: z.literal("report_program"), code, why: Why }),

  // So do the counts. The last one is for either key.
  z.object({
    do: z.literal("count"),
    day: z.iso.date().refine(isRecent),
    counts: z.partialRecord(Used, z.number().int().min(1).max(10_000)),
    version: z.string().regex(/^\d+\.\d+\.\d+$/).max(20),
    language: z.enum(["ar", "en"]),
  }),
  z.object({ do: z.literal("forget") }),
]);
export type Ask = z.infer<typeof Request_>;
export type DayShared = z.infer<typeof Day>;

/** Only what the person agreed to, whatever their phone sent. */
export function onlyShared(days: DayShared[], sees: string[]): DayShared[] {
  return days.map((d) =>
    Object.fromEntries(
      Object.entries(d).filter(([key]) => key === "day" || sees.includes(key)),
    ) as DayShared
  );
}

/** Six letters and numbers nobody mixes up. */
export function makeCode(): string {
  const letters = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"; // 32, so no bias
  return [...crypto.getRandomValues(new Uint8Array(6))]
    .map((n) => letters[n % 32]).join("");
}

/** The phone's own key, as it is kept here. Null when it is not one. */
export async function hashOf(header: string | null): Promise<string | null> {
  const key = header?.match(/^Bearer ([A-Za-z0-9_-]{43})$/)?.[1];
  if (!key) return null;
  const hash = await crypto.subtle.digest(
    "SHA-256",
    new TextEncoder().encode(key),
  );
  return [...new Uint8Array(hash)]
    .map((b) => b.toString(16).padStart(2, "0")).join("");
}

/** A PNG and nothing else. */
export function readPng(base64: string): Uint8Array<ArrayBuffer> | null {
  const bytes = Uint8Array.from(atob(base64), (c) => c.charCodeAt(0));
  const start = [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a];
  return start.every((b, i) => bytes[i] === b) ? bytes : null;
}
