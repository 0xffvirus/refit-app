import { z } from "zod";

export const Meal = z.object({
  found: z.boolean().describe("false when there is no food or drink"),
  name: z.string().describe("a short name for the whole meal"),
  calories: z.number().describe("kcal in everything eaten"),
  protein: z.number().describe("grams"),
  carbs: z.number().describe("grams"),
  fat: z.number().describe("grams"),
});
export const Week = z.object({ summary: z.string() });

/** Everything one sentence said. */
export const Tell = z.object({
  items: z.array(z.object({
    kind: z.enum([
      "water",
      "food",
      "habit",
      "set",
      "weight",
      "steps",
      "sleep",
      "mood",
    ]),
    quote: z.string().describe(
      "the few words of the sentence that say it, copied exactly",
    ),
    which: z.string().describe(
      "habit or set: the name copied exactly from the list. food: a short name for it, with how many. Otherwise empty",
    ),
    amount: z.number().describe(
      "water: ml. habit: how much in its unit, or 0 when only that it was done. steps: steps. sleep: hours. mood: 1 (hard) to 5 (great). Otherwise 0",
    ),
    load: z.number().describe(
      "set: the weight on the bar or in the hands, or 0 when none was said. weight: what they weigh. The number as it was said, not converted. Otherwise 0",
    ),
    kcal: z.number().describe("food: kcal in all of it. Otherwise 0"),
    reps: z.number().describe("set: repetitions, or seconds held. Otherwise 0"),
    sets: z.number().describe("set: how many of them. Otherwise 0"),
    protein: z.number().describe("food: grams. Otherwise 0"),
    carbs: z.number().describe("food: grams. Otherwise 0"),
    fat: z.number().describe("food: grams. Otherwise 0"),
  })),
  missed: z.string().describe("the words that were left out, or empty"),
  answer: z.enum(["none", "day", "week"]),
  question: z.object({
    text: z.string().describe("a short question, at most eight words"),
    options: z.array(z.object({
      label: z.string().describe("one to three words"),
      say: z.string().describe(
        "a whole sentence that answers it, such as: I drank two glasses of water",
      ),
    })).describe("two or three likely answers"),
  }).nullable().describe(
    "what to ask when something they did can't be logged without it, such as how much water. Otherwise null",
  ),
});
/** What the AI heard. */
export type Heard = z.infer<typeof Tell>;
/** What the app gets: weights in kg, and the amount of food in kcal. */
export type Told = Omit<Heard, "items"> & {
  items: Omit<Heard["items"][number], "kcal" | "load">[];
};

/** A training program in pictures of another app, a note or a page. */
// Whole numbers: with z.number() the model can write zeros without an end.
export const Program = z.object({
  name: z.string().describe("the program's own name, or empty"),
  days: z.array(z.object({
    name: z.string().describe("its heading as written"),
    exercises: z.array(z.object({
      name: z.string().describe("its usual English name, such as Bench Press"),
      tool: z.enum([
        "barbell",
        "dumbbell",
        "kettlebell",
        "cable",
        "machine",
        "band",
        "bodyweight",
        "not written",
      ]).describe("what it is done with"),
      sets: z.int().describe("working sets, or 0 when not shown"),
      reps: z.int().describe(
        "repetitions of one set, the higher of a range, or 0",
      ),
      seconds: z.int().describe("for one that is held or timed, or 0"),
      rest: z.int().describe(
        "seconds of rest after a set: 150 for 2:30. 0 when not shown",
      ),
      superset: z.boolean().describe(
        "true when it is done together with the next one",
      ),
    })),
  })),
});

const MAX_BODY = 4_000_000; // an app photo is about 1 MB
const language = z.enum(["ar", "en"]);

// The app never signs anyone in, so every ID is one RevenueCat made up.
const user = z.string().regex(/^\$RCAnonymousID:[0-9a-f]{32}$/);

export const AiRequestSchema = z.discriminatedUnion("kind", [
  z.object({
    kind: z.literal("meal"),
    user,
    language,
    text: z.string().trim().max(500).default(""),
    image: z.string().regex(/^[A-Za-z0-9+/]+=*$/).optional(), // PNG
  }).refine((r) => r.text !== "" || r.image, "empty meal"),
  z.object({
    kind: z.literal("week"),
    user,
    language,
    numbers: z.record(z.string().max(40), z.string().max(80))
      .refine((n) => Object.keys(n).length <= 20),
  }),
  z.object({
    kind: z.literal("tell"),
    user,
    language,
    text: z.string().trim().min(1).max(300),
    habits: z.array(z.string().max(120)).max(40),
    exercises: z.array(z.string().max(60)).max(80),
    pounds: z.boolean().default(false),
  }),
  z.object({
    kind: z.literal("program"),
    user,
    language,
    images: z.array(z.string().regex(/^[A-Za-z0-9+/]+=*$/)).min(1).max(4), // PNG
  }),
]);
export type AiRequest = z.infer<typeof AiRequestSchema>;

export type Dependencies = {
  isSubscriber: (user: string) => Promise<boolean>;
  take: (user: string, subscriber: boolean) => Promise<string>;
  giveBack: (user: string, subscriber: boolean) => Promise<void>;
  /** Asks the AI. Null when there is no usable answer. */
  ask: (request: AiRequest) => Promise<unknown>;
};

const error = (code: string, status: number) =>
  Response.json({ error: code }, { status });

export async function handle(
  req: Request,
  deps: Dependencies,
): Promise<Response> {
  if (req.method !== "POST") return error("method", 405);
  if (Number(req.headers.get("content-length") ?? 0) > MAX_BODY) {
    return error("too_large", 413);
  }
  let request: AiRequest;
  try {
    const body = await req.text();
    if (body.length > MAX_BODY) return error("too_large", 413);
    request = AiRequestSchema.parse(JSON.parse(body));
  } catch {
    return error("bad_request", 400);
  }

  let taken = false, subscriber = false;
  try {
    subscriber = await deps.isSubscriber(request.user);
    const allowed = await deps.take(request.user, subscriber);
    if (allowed !== "ok") return error(allowed, 429);
    taken = true;

    const answer = await deps.ask(request);
    if (answer) {
      // What nothing came out of does not count as a use.
      if (
        request.kind === "tell" && isEmpty(answer as Told) ||
        request.kind === "program" &&
          (answer as z.infer<typeof Program>).days.length === 0
      ) {
        await deps.giveBack(request.user, subscriber);
      }
      return Response.json(answer);
    }
  } catch (e) {
    // The message only: never what someone ate or weighs.
    console.error(e instanceof Error ? `${e.name}: ${e.message}` : "error");
  }
  if (taken) await deps.giveBack(request.user, subscriber).catch(() => {});
  return error("failed", 502);
}

/** What is in a chat completion, if it is whole and in the right shape. */
export function readAnswer<T>(completion: unknown, schema: z.ZodType<T>): T {
  const choice = (completion as {
    choices?: { finish_reason?: string; message?: { content?: string } }[];
  })?.choices?.[0];
  if (choice?.finish_reason !== "stop") {
    throw new Error(`AI stopped: ${choice?.finish_reason}`);
  }
  // What it said is not in the error: it is about a person.
  const json = choice.message?.content ?? "";
  let value: unknown;
  try {
    value = JSON.parse(json);
  } catch {
    throw new Error("AI answer is not JSON");
  }
  const answer = schema.safeParse(value);
  if (!answer.success) throw new Error("AI answer has the wrong shape");
  return answer.data;
}

type Entitlement = {
  expires_date: string | null;
  grace_period_expires_date?: string | null;
};

/** Whether RevenueCat's customer has a current `plus` entitlement. */
export function hasPlus(customer: unknown, now = new Date()): boolean {
  const plus = (customer as {
    subscriber?: { entitlements?: Record<string, Entitlement> };
  })?.subscriber?.entitlements?.plus;
  if (!plus) return false;
  if (plus.expires_date === null) return true;
  return [plus.expires_date, plus.grace_period_expires_date]
    .some((d) => d != null && new Date(d) > now);
}

/** Keeps a wild guess from reaching someone's diary. */
export function cleanMeal(meal: z.infer<typeof Meal>) {
  const amount = (n: number, max: number) =>
    Math.round(Math.min(Math.max(n, 0), max));
  return {
    found: meal.found && meal.name.trim() !== "",
    name: meal.name.trim().slice(0, 80),
    calories: amount(meal.calories, 10000),
    protein: amount(meal.protein, 1000),
    carbs: amount(meal.carbs, 1000),
    fat: amount(meal.fat, 1000),
  };
}

const WEEKDAYS = [
  "sun(?:day)?|(?:ال)?[أا]حد",
  "mon(?:day)?|(?:ال)?[إا]ثنين",
  "tue(?:s|sday)?|(?:ال)?ثلاثاء?",
  "wed(?:nesday)?|(?:ال)?[أا]ربعاء?",
  "thu(?:r|rs|rsday)?|(?:ال)?خميس",
  "fri(?:day)?|(?:ال)?جمع[ةه]",
  "sat(?:urday)?|(?:ال)?سبت",
].map((names) =>
  new RegExp(`(?<!\\p{L})(?:يوم\\s+)?(?:${names})(?!\\p{L})`, "giu")
);

/**
 * The day of the week in a heading such as "Push A (Monday)", and the rest.
 * shortcut: one day for each workout, when one is written for two days
 */
function dated(heading: string): { name: string; weekday: number | null } {
  const at = WEEKDAYS.map((day) => heading.search(day));
  const weekday = at.reduce(
    (first, n, day) => n >= 0 && (first < 0 || n < at[first]) ? day : first,
    -1,
  );
  if (weekday < 0) return { name: heading.trim(), weekday: null };
  const name = WEEKDAYS.reduce((rest, day) => rest.replace(day, ""), heading)
    .replace(/\(\s*\)/g, "").replace(/^[\s:،,|/–—-]+|[\s:،,|/–—-]+$/g, "");
  return { name: name || heading.trim(), weekday };
}

/** Keeps only what the app can show: days with something to do in them. */
export function cleanProgram(program: z.infer<typeof Program>) {
  const whole = (n: number, min: number, max: number) =>
    Math.round(Math.min(Math.max(n, min), max));
  return {
    name: program.name.trim().slice(0, 40),
    days: program.days.map((day) => {
      const { name, weekday } = dated(day.name);
      return {
        name: name.slice(0, 40),
        weekday,
        exercises: day.exercises
          .filter((e) => e.name.trim() !== "").slice(0, 20)
          .map((e) => ({
            // Not with a name it could not put into English.
            name: (/^(bodyweight|not written)$/.test(e.tool) ||
                /\p{Script=Arabic}/u.test(e.name)
              ? e.name.trim()
              : `${e.name.trim()} (${e.tool})`).slice(0, 60),
            sets: whole(e.sets, 0, 20),
            reps: whole(e.reps, 0, 100),
            seconds: whole(e.seconds, 0, 3600),
            // The app puts in its own for -1.
            rest: e.rest > 0 ? whole(e.rest, 1, 600) : -1,
            superset: e.superset,
          })),
      };
    }).filter((day) => day.exercises.length > 0).slice(0, 12),
  };
}

const isEmpty = (told: Told) =>
  told.items.length === 0 && !told.question && told.answer === "none";

/** What each kind may be: from, to, and how many decimals it keeps. */
const RANGE = {
  water: [20, 5000, 0],
  food: [0, 10000, 0],
  habit: [0, 100000, 0],
  set: [0, 400, 2],
  weight: [20, 300, 1],
  steps: [1, 100000, 0],
  sleep: [0.5, 16, 2],
  mood: [1, 5, 0],
} as const;

const KILOS = /kg|kilo|كيلو|كجم|كغ|[0-9٠-٩]\s*(k|ك)(?!\p{L})/iu;
const POUNDS = /lbs?(?!\p{L})|pound|باوند|رطل/iu;

/** Keeps only what can be logged as it stands. */
export function cleanTold(
  told: Heard,
  { text, habits, exercises, pounds }: {
    text: string;
    habits: string[];
    exercises: string[];
    pounds: boolean;
  },
): Told {
  const whole = (n: number, max: number) =>
    Math.round(Math.min(Math.max(n, 0), max));
  const lost: string[] = [];
  const items = told.items.flatMap(({ kcal, load, ...item }) => {
    // The app names its exercises like bench_press.
    const plain = (s: string) => s.trim().toLowerCase().replaceAll("_", " ");
    const name = plain(item.which);
    const same = (one: string) => plain(one) === name;
    const exercise = exercises.find(same);
    // A lift is sometimes heard as what the person weighs.
    if (item.kind === "weight" && exercise) item.kind = "set";
    const [min, max, decimals] = RANGE[item.kind];
    // The unit is read from their own words: the model guesses it.
    const heavy = item.kind === "set" || item.kind === "weight";
    const inPounds = heavy &&
      (POUNDS.test(item.quote) || (pounds && !KILOS.test(item.quote)));
    // The weight is sometimes in amount, and so is the number of sets.
    const spare = [item.reps, item.sets].includes(item.amount)
      ? 0
      : item.amount;
    const weight = load || spare;
    const said = item.kind === "food"
      ? kcal
      : inPounds
      ? weight * 0.45359237
      : heavy
      ? weight
      : item.amount;
    const amount = Number(said.toFixed(decimals));
    // The model sometimes writes "none" for a name it should have given.
    const which = item.kind === "food"
      ? (name === "none" || name === "" ? item.quote : item.which).trim()
        .slice(0, 120)
      : item.kind === "habit"
      ? habits.find(same) ?? ""
      : item.kind === "set"
      ? exercise ?? ""
      : "";
    const named = item.kind === "habit" || item.kind === "set" ||
      item.kind === "food";
    const known = (!named || which !== "") &&
      (item.kind !== "set" || item.reps >= 1);
    if (!known || amount < min || amount > max) {
      lost.push(item.quote.trim());
      return [];
    }
    return [{
      ...item,
      amount,
      which,
      quote: item.quote.trim().slice(0, 300),
      reps: whole(item.reps, 600),
      sets: Math.max(whole(item.sets, 10), 1),
      protein: whole(item.protein, 1000),
      carbs: whole(item.carbs, 1000),
      fat: whole(item.fat, 1000),
    }];
  }).slice(0, 8);
  const options = (told.question?.options ?? [])
    .map((o) => ({
      label: o.label.trim().slice(0, 40),
      say: o.say.trim().slice(0, 300),
    }))
    .filter((o) => o.label && o.say)
    .slice(0, 3);
  const question = told.question && options.length > 0
    ? { text: told.question.text.trim().slice(0, 120), options }
    : null;
  // Some models run on into code in the last words they write.
  const left = told.missed.split(/[{}[\]`]/)[0].trim();
  const missed = [left, ...lost.filter((words) => !left.includes(words))]
    .filter(Boolean).join(" … ");
  const nothing = items.length === 0 && !question && told.answer === "none";
  return {
    items,
    question,
    answer: told.answer,
    // Nobody is left to think that something was logged when it was not.
    missed: (missed || (nothing ? text : "")).slice(0, 300),
  };
}
