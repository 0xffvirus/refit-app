import { z } from "zod";

const DAY = 86_400_000;
/** As long as RevenueCat and this page need: shown as "forever". */
export const FOREVER = 36_500;

const id = z.uuid();
const code = z.string().trim().toUpperCase().regex(/^[A-Z0-9]{4,20}$/);
const note = z.string().trim().max(120);
const days = z.int().min(1).max(FOREVER);
/** The ID that About in the app copies. */
const user = z.string().trim().regex(/^\$RCAnonymousID:[0-9a-f]{32}$/);

export const Request_ = z.discriminatedUnion("do", [
  // The only one that needs no key.
  z.object({ do: z.literal("redeem"), code, user }),

  z.object({ do: z.literal("numbers") }),

  z.object({ do: z.literal("codes") }),
  z.object({
    do: z.literal("make"),
    code: code.optional(),
    note,
    days,
    uses: z.int().min(1).max(10_000),
  }),
  z.object({ do: z.literal("pause"), code, paused: z.boolean() }),

  z.object({ do: z.literal("gifts") }),
  z.object({ do: z.literal("give"), user, note, days }),
  z.object({ do: z.literal("take_back"), user }),

  z.object({ do: z.literal("limits") }),
  z.object({
    do: z.literal("limit"),
    name: z.enum(["plus_daily", "free_monthly", "free_daily_total"]),
    // Null goes back to the one of the server.
    value: z.int().min(0).max(100_000).nullable(),
  }),

  z.object({ do: z.literal("reports") }),
  z.object({ do: z.literal("ban"), person: id, banned: z.boolean() }),
  z.object({ do: z.literal("recipe"), recipe: id, up: z.boolean() }),
]);
export type Ask = z.infer<typeof Request_>;

/** When [days] more end: after what they have already, so that a code is never
 * lost on someone who still has Plus. */
export function endOf(customer: unknown, days: number, now = Date.now()): Date {
  const has = (customer as {
    subscriber?: { entitlements?: { plus?: { expires_date: string | null } } };
  })?.subscriber?.entitlements?.plus?.expires_date;
  const from = Math.max(now, has ? Date.parse(has) : now);
  return new Date(Math.min(from + days * DAY, now + FOREVER * DAY));
}
