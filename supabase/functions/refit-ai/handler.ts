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
    amount: z.number().describe(
      "water: ml. food: kcal. habit: how much in its unit, or 0 when only that it was done. set: kg, or 0. weight: kg. steps: steps. sleep: hours. mood: 1 (hard) to 5 (great)",
    ),
    which: z.string().describe(
      "habit or set: the name copied exactly from the list. food: a short name for it, with how many. Otherwise empty",
    ),
    reps: z.number().describe("set: repetitions, or seconds held. Otherwise 0"),
    sets: z.number().describe("set: how many of them. Otherwise 0"),
    protein: z.number().describe("food: grams. Otherwise 0"),
    carbs: z.number().describe("food: grams. Otherwise 0"),
    fat: z.number().describe("food: grams. Otherwise 0"),
  })),
  question: z.object({
    text: z.string().describe("a short question, at most eight words"),
    options: z.array(z.object({
      label: z.string().describe("one to three words"),
      say: z.string().describe("the whole sentence that answers it"),
    })).describe("two or three likely answers"),
  }).nullable(),
  answer: z.enum(["none", "day", "week"]),
  missed: z.string().describe("the words that were left out, or empty"),
});
export type Told = z.infer<typeof Tell>;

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
      // A sentence nothing came out of is not one of the month's uses.
      if (request.kind === "tell" && isEmpty(answer as Told)) {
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

/** Keeps only what can be logged as it stands. */
export function cleanTold(
  told: Told,
  { habits, exercises }: { habits: string[]; exercises: string[] },
): Told {
  const whole = (n: number, max: number) =>
    Math.round(Math.min(Math.max(n, 0), max));
  const items = told.items.flatMap((item) => {
    const [min, max, decimals] = RANGE[item.kind];
    const amount = Number(item.amount.toFixed(decimals));
    const which = item.which.trim().slice(0, 120);
    const known = item.kind === "habit"
      ? habits.includes(which)
      : item.kind === "set"
      ? exercises.includes(which) && item.reps >= 1
      : item.kind !== "food" || which !== "";
    if (!known || amount < min || amount > max) return [];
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
  return {
    items,
    question: told.question && options.length > 0
      ? { text: told.question.text.trim().slice(0, 120), options }
      : null,
    answer: told.answer,
    missed: told.missed.trim().slice(0, 300),
  };
}
