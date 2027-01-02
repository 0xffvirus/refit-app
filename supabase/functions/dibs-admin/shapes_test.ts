import { assertEquals } from "@std/assert";
import { makeCode } from "../dibs-people/shapes.ts";
import { endOf, FOREVER, Request_ } from "./shapes.ts";

const user = `$RCAnonymousID:${"0a".repeat(16)}`;
const read = (ask: unknown) => Request_.safeParse(ask);

Deno.test("reads what people type and paste", () => {
  const ask = read({ do: "redeem", code: " friends27 ", user: ` ${user}\n` });
  assertEquals(ask.data, { do: "redeem", code: "FRIENDS27", user });
  assertEquals(read({ do: "redeem", code: makeCode(), user }).success, true);
});

Deno.test("refuses what is not an ID, a code or a number of days", () => {
  for (const bad of ["", "someone", `${user}/x`, user.toUpperCase()]) {
    assertEquals(
      read({ do: "redeem", code: "FRIENDS", user: bad }).success,
      false,
    );
  }
  for (const code of ["", "ABC", "TWO WORDS", "A".repeat(21)]) {
    assertEquals(read({ do: "redeem", code, user }).success, false);
  }
  for (const days of [0, -1, 1.5, FOREVER + 1]) {
    assertEquals(read({ do: "give", user, note: "", days }).success, false);
  }
});

Deno.test("adds days to what someone already has", () => {
  const now = Date.parse("2027-01-02T00:00:00Z");
  const has = (expires_date: string | null) => ({
    subscriber: { entitlements: { plus: { expires_date } } },
  });
  const end = (customer: unknown, days = 30) =>
    endOf(customer, days, now).toISOString().slice(0, 10);
  assertEquals(end({ subscriber: { entitlements: {} } }), "2027-02-01");
  assertEquals(end(has("2026-12-01T00:00:00Z")), "2027-02-01");
  assertEquals(end(has("2027-01-12T00:00:00Z")), "2027-02-11");
  assertEquals(end(has(null)), "2027-02-01");
  // Forever twice is still forever, not two hundred years.
  const forever = endOf({}, FOREVER, now);
  assertEquals(endOf(has(forever.toISOString()), FOREVER, now), forever);
});
