import { createClient } from "@supabase/supabase-js";
import { hasPlus } from "../refit-ai/handler.ts";
import {
  type Ask,
  type DayShared,
  hashOf,
  makeCode,
  onlyShared,
  readPng,
  Request_,
} from "./shapes.ts";

const env = (name: string) => {
  const value = Deno.env.get(name);
  if (!value) throw new Error(`${name} is not set`);
  return value;
};
const db = createClient(
  env("SUPABASE_URL"),
  JSON.parse(env("SUPABASE_SECRET_KEYS")).default,
);

const MAX_BODY = 2_700_000; // a photo is the largest thing anyone sends
const DAY = 86_400_000;

/** How often in a day. Keys are free to make up, so new ones are counted for
 * everyone together. */
const LIMITS = {
  new: 500,
  name: 10,
  code: 20,
  find: 20,
  note: 80,
  post: 10,
  report: 20,
  // shortcut: one number for everyone, raise it when `busy` shows in the logs.
  usage: 20_000,
  give: 20,
  // Each can take 30 kB for 90 days.
  given: 300,
  get: 50,
  // Codes can't be guessed with this many tries.
  got: 20_000,
};

class Refused extends Error {
  constructor(readonly code: string, readonly status: number) {
    super(code);
  }
}

/** The data of a question to the database, or an error with its code only. */
async function get<T>(
  question: PromiseLike<{ data: T; error: { code?: string } | null }>,
): Promise<NonNullable<T>> {
  const { data, error } = await question;
  if (error) throw new Error(`database ${error.code}`);
  return data as NonNullable<T>;
}

async function take(person: string, what: keyof typeof LIMITS) {
  const ok = await get(
    db.rpc("take_people_use", {
      p_person: person,
      p_what: what,
      p_limit: LIMITS[what],
    }),
  );
  if (!ok) throw new Refused(person ? "limit" : "busy", 429);
}

type Link = {
  id: string;
  person: string;
  coach: string;
  sees: string[];
  days: unknown[];
  days_at: string | null;
  looked_at: string | null;
};

/** A link this person is one side of. */
async function linkOf(me: string, id: string): Promise<Link> {
  const link = await get(
    db.from("coach_links").select("*").eq("id", id).maybeSingle(),
  );
  if (!link || (link.person !== me && link.coach !== me)) {
    throw new Refused("gone", 404);
  }
  return link;
}

/** Asked on the spot, and the ID is not kept. */
async function isSubscriber(user: string) {
  const response = await fetch(
    `https://api.revenuecat.com/v1/subscribers/${encodeURIComponent(user)}`,
    {
      headers: { Authorization: `Bearer ${env("REVENUECAT_SECRET_KEY")}` },
      signal: AbortSignal.timeout(10_000),
    },
  );
  if (!response.ok) throw new Error(`RevenueCat ${response.status}`);
  return hasPlus(await response.json());
}

const notesOf = (link: string) =>
  get(
    db.from("coach_notes")
      .select("id, from_coach, kind, body, state, seen, made_at")
      .eq("link", link).order("made_at", { ascending: false }).limit(30),
  );

const removePhotos = async (paths: (string | null)[]) => {
  const there = paths.filter((p) => p != null);
  if (there.length === 0) return;
  const { error } = await db.storage.from("recipes").remove(there);
  if (error) throw new Error("storage");
};

async function mine(me: string, name: string, days?: Ask & { do: "mine" }) {
  // What a phone has not renewed for two weeks goes away.
  await get(
    db.from("coach_links").update({ days: [], days_at: null })
      .lt("days_at", new Date(Date.now() - 14 * DAY).toISOString()),
  );
  const [link, people, recipes] = await Promise.all([
    get(
      db.from("coach_links")
        .select(
          "id, sees, looked_at, coach:people!coach_links_coach_fkey(name)",
        )
        .eq("person", me).maybeSingle(),
    ),
    get(
      db.from("coach_links")
        .select("id, days_at, person:people!coach_links_person_fkey(name)")
        .eq("coach", me).order("made_at"),
    ),
    get(
      db.from("public_recipes").select("id, source, name, status")
        .eq("author", me).order("made_at", { ascending: false }),
    ),
  ]);
  if (link && days?.days) {
    await get(
      db.from("coach_links").update({
        days: onlyShared(days.days, link.sees),
        days_at: new Date().toISOString(),
      }).eq("id", link.id),
    );
  }
  const nameIn = (p: unknown) => (p as { name: string }).name;
  const unread = people.length === 0 ? [] : await get(
    db.from("coach_notes").select("link").eq("from_coach", false)
      .eq("seen", false).in("link", people.map((p) => p.id)),
  );
  return {
    name,
    coach: link && {
      link: link.id,
      name: nameIn(link.coach),
      sees: link.sees,
      looked_at: link.looked_at,
      notes: await notesOf(link.id),
    },
    people: people.map((p) => ({
      link: p.id,
      name: nameIn(p.person),
      days_at: p.days_at,
      unread: unread.filter((n) => n.link === p.id).length,
    })),
    recipes,
  };
}

async function report(me: string, ask: Ask & { do: "report" }) {
  await take(me, "report");
  if (ask.recipe) {
    await get(
      db.rpc("report_recipe", {
        p_reporter: me,
        p_recipe: ask.recipe,
        p_why: ask.why,
      }),
    );
    return;
  }
  const link = await linkOf(me, ask.link!);
  const other = link.coach === me ? link.person : link.coach;
  const said = (await notesOf(link.id))
    .filter((n) => n.from_coach === (link.person === me));
  await get(
    db.from("reports").insert({
      reporter: me,
      about: other,
      why: ask.why,
      said,
    }),
  );
  await get(
    db.from("blocks").upsert({ person: me, blocked: other }),
  );
  await get(db.from("coach_links").delete().eq("id", link.id));
}

async function post(me: string, ask: Ask & { do: "post" }) {
  await take(me, "post");
  const photo = ask.photo == null ? null : readPng(ask.photo);
  if (ask.photo != null && !photo) throw new Refused("bad_request", 400);
  const before = await get(
    db.from("public_recipes").select("photo")
      .eq("author", me).eq("source", ask.source).maybeSingle(),
  );
  const path = photo && `${me}/${crypto.randomUUID()}.png`;
  if (photo && path) {
    const { error } = await db.storage.from("recipes")
      .upload(path, photo, { contentType: "image/png" });
    if (error) throw new Error("storage");
  }
  // A changed recipe is looked at again.
  await get(
    db.from("public_recipes").upsert({
      author: me,
      source: ask.source,
      name: ask.recipe.name,
      recipe: ask.recipe,
      photo: path,
      status: "waiting",
      made_at: new Date().toISOString(),
    }, { onConflict: "author,source" }),
  );
  await removePhotos([before?.photo ?? null]);
}

async function browse(me: string, ask: Ask & { do: "browse" }) {
  const found = await get(
    db.rpc("browse_recipes", {
      p_person: me,
      p_language: ask.language,
      p_search: ask.search,
      p_before: ask.before ?? null,
    }),
  ) as {
    id: string;
    author: string;
    by_name: string;
    recipe: unknown;
    photo: string | null;
    made_at: string;
  }[];
  const paths = found.flatMap((r) => r.photo ?? []);
  const { data } = paths.length === 0
    ? { data: [] }
    : await db.storage.from("recipes").createSignedUrls(paths, 3600);
  const urls = new Map(data?.map((d) => [d.path, d.signedUrl]));
  return {
    recipes: found.map((r) => ({
      id: r.id,
      by: r.by_name,
      mine: r.author === me,
      recipe: r.recipe,
      photo: (r.photo && urls.get(r.photo)) ?? null,
      made_at: r.made_at,
    })),
  };
}

async function answer(ask: Ask, hash: string): Promise<object> {
  if (ask.do === "count") {
    await take("", "usage");
    await get(
      db.rpc("count_usage", {
        p_person: hash,
        p_day: ask.day,
        p_counts: ask.counts,
        p_version: ask.version,
        p_language: ask.language,
      }),
    );
    return {};
  }
  if (ask.do === "forget") {
    await get(db.from("usage_days").delete().eq("person", hash));
    await get(db.from("shared_programs").delete().eq("owner", hash));
    return {};
  }
  if (ask.do === "give_program") {
    await take(hash, "give");
    await take("", "given");
    const code = await get(
      db.rpc("give_program", {
        p_owner: hash,
        p_source: ask.source,
        p_code: makeCode(),
        p_program: ask.program,
      }),
    );
    if (!code) throw new Refused("gone", 404);
    return { code };
  }
  if (ask.do === "get_program") {
    await take(hash, "get");
    await take("", "got");
    const found = await get(
      db.from("shared_programs").select("program").eq("code", ask.code)
        .is("reported", null).gt("ends_at", new Date().toISOString())
        .maybeSingle(),
    );
    if (!found) throw new Refused("gone", 404);
    return { program: found.program };
  }
  if (ask.do === "report_program") {
    await take(hash, "report");
    await get(
      db.from("shared_programs").update({ reported: ask.why })
        .eq("code", ask.code).is("reported", null),
    );
    return {};
  }
  let person = await get(
    db.from("people").select("id, name, banned").eq("key_hash", hash)
      .maybeSingle(),
  );
  if (ask.do === "leave") {
    if (!person) return {};
    const photos = await get(
      db.from("public_recipes").select("photo").eq("author", person.id),
    );
    await removePhotos(photos.map((p) => p.photo));
    await get(db.from("people").delete().eq("id", person.id));
    await get(db.from("people_uses").delete().eq("person", person.id));
    return {};
  }
  if (!person) {
    // Looking at recipes needs no name.
    if (ask.do === "browse") {
      return await browse("00000000-0000-0000-0000-000000000000", ask);
    }
    if (ask.do !== "name") throw new Refused("nobody", 401);
    await take("", "new");
    person = await get(
      db.from("people").insert({ key_hash: hash, name: ask.name })
        .select("id, name, banned").single(),
    );
    return await mine(person.id, person.name);
  }
  if (person.banned) throw new Refused("banned", 403);
  const me: string = person.id;

  switch (ask.do) {
    case "name":
      await take(me, "name");
      await get(db.from("people").update({ name: ask.name }).eq("id", me));
      return await mine(me, ask.name);
    case "mine":
      return await mine(me, person.name, ask);

    case "code": {
      await take(me, "code");
      if (!ask.plus || !await isSubscriber(ask.plus)) {
        // One person is free. So is one code at a time, or several could be
        // given out before the first is used.
        const people = await get(
          db.from("coach_links").select("id").eq("coach", me).limit(1),
        );
        if (people.length > 0) throw new Refused("plus", 402);
        await get(db.from("coach_codes").delete().eq("coach", me));
      }
      const code = makeCode();
      await get(
        db.from("coach_codes").insert({
          code,
          coach: me,
          ends_at: new Date(Date.now() + 7 * DAY).toISOString(),
        }),
      );
      await get(
        db.from("coach_codes").delete().lt("ends_at", new Date().toISOString()),
      );
      return { code };
    }
    case "find": {
      await take(me, "find");
      const found = await get(
        db.from("coach_codes").select("coach, people(name, banned)")
          .eq("code", ask.code).gt("ends_at", new Date().toISOString())
          .maybeSingle(),
      );
      const coach = found?.people as unknown as
        | { name: string; banned: boolean }
        | undefined;
      if (!found || !coach || coach.banned || found.coach === me) {
        throw new Refused("gone", 404);
      }
      return { name: coach.name };
    }
    case "connect": {
      await take(me, "find");
      const { data, error } = await db.rpc("connect_coach", {
        p_person: me,
        p_code: ask.code,
        p_sees: [...new Set(ask.sees)],
      });
      if (error) throw new Error(`database ${error.code}`);
      if (!data) throw new Refused("gone", 404);
      return await mine(me, person.name);
    }
    case "share": {
      const link = await get(
        db.from("coach_links").select("id, days").eq("person", me)
          .maybeSingle(),
      );
      if (!link) throw new Refused("gone", 404);
      // What is switched off is gone here at once.
      await get(
        db.from("coach_links").update({
          sees: [...new Set(ask.sees)],
          days: onlyShared(link.days, ask.sees),
        }).eq("id", link.id),
      );
      return {};
    }
    case "stop":
      await linkOf(me, ask.link);
      await get(db.from("coach_links").delete().eq("id", ask.link));
      return {};
    case "look": {
      const link = await linkOf(me, ask.link);
      const coach = link.coach === me;
      await get(
        db.from("coach_notes").update({ seen: true }).eq("link", link.id)
          .eq("from_coach", !coach).eq("seen", false),
      );
      if (coach) {
        await get(
          db.from("coach_links").update({ looked_at: new Date().toISOString() })
            .eq("id", link.id),
        );
      }
      return {
        sees: link.sees,
        // Again, in case something was switched off while the days came in.
        days: onlyShared(link.days as DayShared[], link.sees),
        days_at: link.days_at,
        notes: await notesOf(link.id),
      };
    }
    case "note": {
      await take(me, "note");
      const link = await linkOf(me, ask.link);
      const coach = link.coach === me;
      if (!coach && ask.note.kind !== "note") {
        throw new Refused("bad_request", 400);
      }
      const made = await get(
        db.from("coach_notes").insert({
          link: link.id,
          from_coach: coach,
          ...ask.note,
        }).select("id").single(),
      );
      return { id: made.id };
    }
    case "answer": {
      const note = await get(
        db.from("coach_notes").select("link, from_coach, kind")
          .eq("id", ask.note).maybeSingle(),
      );
      if (!note) throw new Refused("gone", 404);
      const link = await linkOf(me, note.link);
      if (link.person !== me || !note.from_coach || note.kind === "note") {
        throw new Refused("gone", 404);
      }
      await get(
        db.from("coach_notes").update({ state: ask.state }).eq("id", ask.note),
      );
      return {};
    }

    case "browse":
      return await browse(me, ask);
    case "post":
      await post(me, ask);
      return {};
    case "unpost": {
      const gone = await get(
        db.from("public_recipes").delete().eq("author", me)
          .eq("source", ask.source).select("photo"),
      );
      await removePhotos(gone.map((r) => r.photo));
      return {};
    }
    case "report":
      await report(me, ask);
      return {};
    case "block": {
      const recipe = await get(
        db.from("public_recipes").select("author").eq("id", ask.recipe)
          .maybeSingle(),
      );
      if (!recipe || recipe.author === me) throw new Refused("gone", 404);
      await get(
        db.from("blocks").upsert({ person: me, blocked: recipe.author }),
      );
      return {};
    }
  }
}

const refuse = (code: string, status: number) =>
  Response.json({ error: code }, { status });

Deno.serve(async (req) => {
  if (req.method !== "POST") return refuse("method", 405);
  if (Number(req.headers.get("content-length") ?? 0) > MAX_BODY) {
    return refuse("too_large", 413);
  }
  const hash = await hashOf(req.headers.get("authorization"));
  if (!hash) return refuse("nobody", 401);
  let ask: Ask;
  try {
    const body = await req.text();
    if (body.length > MAX_BODY) return refuse("too_large", 413);
    ask = Request_.parse(JSON.parse(body));
  } catch {
    return refuse("bad_request", 400);
  }
  try {
    return Response.json(await answer(ask, hash));
  } catch (e) {
    if (e instanceof Refused) return refuse(e.code, e.status);
    // The message only: never what someone wrote or did.
    console.error(ask.do, e instanceof Error ? e.message : "error");
    return refuse("failed", 502);
  }
});
