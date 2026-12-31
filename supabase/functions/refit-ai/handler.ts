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
]);
export type AiRequest = z.infer<typeof AiRequestSchema>;

export type Dependencies = {
  isSubscriber: (user: string) => Promise<boolean>;
  take: (user: string, subscriber: boolean) => Promise<string>;
  giveBack: (user: string) => Promise<void>;
  /** Asks Claude. Null when there is no usable answer. */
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

  let taken = false;
  try {
    const subscriber = await deps.isSubscriber(request.user);
    const allowed = await deps.take(request.user, subscriber);
    if (allowed !== "ok") return error(allowed, 429);
    taken = true;

    const answer = await deps.ask(request);
    if (answer) return Response.json(answer);
  } catch (e) {
    // The message only: never what someone ate or weighs.
    console.error(e instanceof Error ? `${e.name}: ${e.message}` : "error");
  }
  if (taken) await deps.giveBack(request.user).catch(() => {});
  return error("failed", 502);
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
