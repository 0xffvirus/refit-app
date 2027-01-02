import { ask as send, longDate } from "./ask.js";

/** An element. Words only ever go in as text, never as HTML. */
function h(name, props = {}, ...children) {
  const { class: className, label, ...rest } = props;
  const element = Object.assign(document.createElement(name), rest);
  if (className) element.className = className;
  if (label) element.setAttribute("aria-label", label);
  element.append(...children.flat().filter((c) => c != null && c !== false));
  return element;
}

const KEY = "admin_key";
let key = null;
try {
  key = localStorage.getItem(KEY);
} catch {
  // Blocked storage: the key is asked for each time.
}

const PROBLEMS = {
  key: "That key isn't right.",
  exists: "There is already a code with this name.",
  code: "A code is 4 to 20 letters and numbers, A to Z, without spaces.",
  user: "That isn't an ID from Dibs. It starts with $RCAnonymousID:",
  nobody: "No Dibs has this ID. Ask for it again.",
  uses: "How many people: 1 to 10,000.",
  value: "A whole number from 0 to 100,000.",
};
const problemOf = (e) => PROBLEMS[e.message] ?? "That didn't work. Try again.";

let saidUntil;
function say(text) {
  const place = document.getElementById("said");
  place.textContent = text;
  clearTimeout(saidUntil);
  saidUntil = setTimeout(() => place.textContent = "", 4000);
}

async function ask(body) {
  try {
    return await send(body, key);
  } catch (e) {
    if (e.message === "key") leave();
    throw e;
  }
}

/** A button that asks something and then shows the section again. */
const act = (text, body, done) =>
  h("button", {
    type: "button",
    async onclick() {
      this.disabled = true;
      try {
        await ask(body);
        say(done);
        await show();
      } catch (e) {
        say(problemOf(e));
        this.disabled = false;
      }
    },
  }, text);

/** A coloured patch with a form. [read] gives the request. */
function form(content, button, read, done) {
  const problem = h("p", { class: "problem", role: "alert" });
  const send = h("button", { class: "main" }, button);
  return h("form", {
    class: "field",
    async onsubmit(event) {
      event.preventDefault();
      problem.textContent = "";
      send.disabled = true;
      try {
        await done(await ask(read()));
      } catch (e) {
        problem.textContent = problemOf(e);
      }
      send.disabled = false;
    },
  }, content, send, problem);
}

const rows = (items, empty) =>
  items.length ? h("ul", { class: "rows" }, items) : h("p", { class: "quiet" }, empty);
const row = (title, line, ...rest) =>
  h("li", {}, h("div", { class: "what" }, h("b", {}, title), line && h("p", {}, line)), rest);

const LENGTHS = [
  [7, "a week"],
  [30, "a month"],
  [90, "3 months"],
  [180, "6 months"],
  [365, "a year"],
  [36500, "forever"],
];
const lengthOf = (days) => LENGTHS.find(([d]) => d === days)?.[1] ?? `${days} days`;
const lengthChoice = () => {
  const choice = h("select", { label: "How long" }, LENGTHS.map(([d, text]) => h("option", { value: d }, text)));
  choice.value = 30;
  return choice;
};
const field = (label, props = {}) =>
  h("input", { label, autocomplete: "off", ...props });

const linkOf = (code) => `${location.origin}/?code=${code}`;
async function share(code) {
  const url = linkOf(code);
  try {
    if (navigator.share && matchMedia("(pointer: coarse)").matches) {
      await navigator.share({ url });
    } else {
      await navigator.clipboard.writeText(url);
      say("Link copied");
    }
  } catch (e) {
    if (e.name !== "AbortError") say(url);
  }
}
const shareButton = (code) =>
  h("button", { type: "button", onclick: () => share(code) }, "Share link");

const SECTIONS = {
  codes: ["Codes", async () => {
    const { codes } = await ask({ do: "codes" });
    const days = lengthChoice();
    const uses = field("How many people", { value: 10, inputMode: "numeric", required: true });
    const note = field("Who it is for", { placeholder: "my friends", maxLength: 120 });
    const code = field("The code", { placeholder: "anything", maxLength: 20, autocapitalize: "characters" });
    return [
      form(
        h("p", { class: "sentence" }, "Make a code for ", note, " that gives ", days, " of Plus to ", uses, " people, and call it ", code, "."),
        "Make the code",
        () => ({
          do: "make",
          note: note.value,
          days: Number(days.value),
          uses: Number(uses.value),
          code: code.value.trim() || undefined,
        }),
        async (made) => {
          await show();
          say(`${made.code} is ready to share`);
        },
      ),
      h("h2", {}, "Your codes"),
      rows(
        codes.map((c) => {
          const item = row(
            c.code,
            [c.note, lengthOf(c.days), `${c.used} of ${c.max_uses} used`, c.paused && "off"].filter(Boolean).join(", "),
            !c.paused && c.used < c.max_uses && shareButton(c.code),
            act(c.paused ? "Turn on" : "Turn off", { do: "pause", code: c.code, paused: !c.paused }, c.paused ? `${c.code} works again` : `${c.code} is off. Who used it keeps Plus.`),
          );
          if (c.paused) item.firstChild.classList.add("off");
          return item;
        }),
        "None yet.",
      ),
    ];
  }],

  people: ["People", async () => {
    const { gifts } = await ask({ do: "gifts" });
    const days = lengthChoice();
    const user = field("Their ID", { placeholder: "their ID", required: true, autocapitalize: "off", spellcheck: false });
    const note = field("Their name", { placeholder: "a friend", maxLength: 120 });
    return [
      form(
        h("p", { class: "sentence" }, "Give ", note, " ", days, " of Plus. Their ID is ", user, "."),
        "Give Plus",
        () => ({ do: "give", user: user.value, note: note.value, days: Number(days.value) }),
        async () => {
          await show();
          say("They have Plus now");
        },
      ),
      h("p", { class: "quiet" }, "They find it in Dibs under Progress, Settings, About, Your ID. It changes when the app is installed again, and then Plus has to be given again."),
      h("h2", {}, "Who got Plus"),
      rows(
        gifts.map((g) => {
          const over = new Date(g.ends_at) <= new Date();
          const until = longDate(g.ends_at);
          const item = row(
            g.note || g.promo_codes?.note || "Somebody",
            [g.code && `with ${g.code}`, over ? `ended ${until}` : until ? `until ${until}` : "forever", `ID …${g.user_id.slice(-6)}`].filter(Boolean).join(", "),
            !over && act("Take back", { do: "take_back", user: g.user_id }, "Plus was taken back. What they paid for stays."),
          );
          if (over) item.firstChild.classList.add("off");
          return item;
        }),
        "Nobody yet.",
      ),
    ];
  }],

  numbers: ["Numbers", async () => {
    const n = await ask({ do: "numbers" });
    const number = (title, line, value) => row(title, line, h("span", { class: "number" }, value.toLocaleString("en")));
    const most = Math.max(1, ...n.parts.map((p) => p.people));
    return [
      h("div", { class: "field" }, h("h1", {}, `${n.free_today + n.plus_today} AI ${n.free_today + n.plus_today === 1 ? "use" : "uses"} today`)),
      h("h2", {}, "The AI"),
      rows([
        number("With Plus", "today", n.plus_today),
        number("Free", "today", n.free_today),
        number("Free", "this month", n.free_month),
      ]),
      h("h2", {}, "People"),
      rows([
        number("Have Plus from you", "given or with a code", n.gifts),
        number("Have a coach", null, n.coached),
      ]),
      h("h2", {}, "What they open"),
      h("p", { class: "quiet" }, `Last 7 days, from the ${n.counted} who said yes to being counted.`),
      rows(
        n.parts.map((p) => {
          const fill = h("i");
          fill.style.width = `${100 * p.people / most}%`;
          return row(p.part, `${p.people} ${p.people === 1 ? "person" : "people"}, ${p.times} times`, h("div", { class: "bar" }, fill));
        }),
        "Nothing was counted yet.",
      ),
      h("p", { class: "quiet" }, "Sales and subscribers are in RevenueCat."),
    ];
  }],

  limits: ["AI limits", async () => {
    const { limits } = await ask({ do: "limits" });
    // The fallbacks of refit-ai.
    return [
      h("div", { class: "field" }, h("h1", {}, "How much AI people get"), h("p", {}, "Counts from the next use on. 0 switches it off.")),
      h("h2", {}, "Limits"),
      rows([
        ["free_monthly", "Free, each person", "in a month. The app says 5.", 5],
        ["plus_daily", "Plus, each person", "in a day. The app says 50.", 50],
        ["free_daily_total", "Free, everyone together", "in a day. This is what caps your costs.", 100],
      ].map(([name, title, line, usual]) => {
        const changed = limits.find((l) => l.name === name);
        const value = field(title, { value: changed?.value ?? usual, inputMode: "numeric" });
        const save = h("button", {}, "Save");
        const item = row(title, line);
        item.append(h("form", {
          async onsubmit(event) {
            event.preventDefault();
            save.disabled = true;
            try {
              const typed = value.value.trim();
              await ask({ do: "limit", name, value: typed === "" ? NaN : Number(typed) });
              say("Saved");
              await show();
            } catch (e) {
              say(problemOf(e));
              save.disabled = false;
            }
          },
        }, value, " ", save));
        if (changed) item.append(act(`Back to ${usual}`, { do: "limit", name, value: null }, `Back to ${usual}`));
        return item;
      })),
    ];
  }],

  reports: ["Reports", async () => {
    const { reports, waiting, banned } = await ask({ do: "reports" });
    const ban = (person, on) =>
      act(on ? "Ban" : "Let back in", { do: "ban", person: person.id, banned: on }, on ? `${person.name} is banned` : `${person.name} is back`);
    const count = reports.filter((r) => !r.about.banned).length + waiting.length;
    return [
      h("div", { class: "field" }, h("h1", {}, count ? `${count} to look at` : "Nothing to look at")),
      h("h2", {}, "Reports"),
      rows(
        reports.map((r) => {
          const said = (r.said ?? []).map((n) => h("p", {}, n.body.text ?? n.kind));
          return row(
            r.about.name,
            [r.why, r.recipe && `recipe “${r.recipe.name}”`, longDate(r.made_at)].filter(Boolean).join(", "),
            r.about.banned ? h("span", { class: "quiet" }, "banned") : ban(r.about, true),
            said.length > 0 && h("details", {}, h("summary", {}, "What they wrote"), said),
          );
        }),
        "No reports.",
      ),
      h("h2", {}, "Recipes that wait"),
      rows(
        waiting.map((w) =>
          h("li", {},
            w.photo && h("img", { src: w.photo, alt: "" }),
            h("div", { class: "what" }, h("b", {}, w.recipe.name), h("p", {}, `by ${w.by.name}`)),
            act("Turn down", { do: "recipe", recipe: w.id, up: false }, "Turned down"),
            act("Put up", { do: "recipe", recipe: w.id, up: true }, "It is up"),
            h("details", {}, h("summary", {}, "Read it"),
              (w.recipe.ingredients ?? []).map((i) => h("p", {}, [i.amount, i.unit, i.name].filter(Boolean).join(" "))),
              (w.recipe.steps ?? []).map((s, n) => h("p", {}, `${n + 1}. ${s.text}`))),
          )
        ),
        "No recipes. Sharing them is switched off in the app.",
      ),
      banned.length > 0 && h("h2", {}, "Banned"),
      banned.length > 0 && rows(banned.map((p) => row(p.name, null, ban(p, false)))),
    ];
  }],
};

let open = "codes";
let asked = 0;
const main = h("main");
const nav = h("nav", { label: "Sections" },
  h("img", { src: "ears.svg", alt: "" }),
  Object.entries(SECTIONS).map(([name, [title]]) =>
    h("button", { type: "button", value: name, onclick: () => go(name) }, title)
  ),
  h("button", { type: "button", class: "leave", onclick: leave }, "Sign out"));

/** Loads the open section. A slow one doesn't show over a newer one. */
async function show() {
  const mine = ++asked;
  const content = await SECTIONS[open][1]();
  if (mine === asked) main.replaceChildren(...content.filter(Boolean));
}

async function go(name) {
  open = name;
  scrollTo(0, 0);
  document.body.dataset.world = name;
  for (const b of nav.querySelectorAll("button[value]")) {
    if (b.value === name) b.setAttribute("aria-current", "page");
    else b.removeAttribute("aria-current");
  }
  main.replaceChildren(h("p", { class: "quiet" }, "One moment"));
  try {
    await show();
  } catch (e) {
    if (e.message === "key") return;
    main.replaceChildren(
      h("p", {}, problemOf(e)),
      h("button", { type: "button", onclick: () => go(name) }, "Try again"),
    );
  }
}

function put(...content) {
  document.body.replaceChildren(...content, document.getElementById("said"));
}

function enter() {
  document.body.className = "";
  put(h("div", { class: "panel" }, nav, main));
  go(open);
}

function leave() {
  key = null;
  try {
    localStorage.removeItem(KEY);
  } catch { /* nothing was kept */ }
  asked++;
  delete document.body.dataset.world;
  document.body.className = "door";
  const problem = h("p", { class: "problem", role: "alert" });
  const typed = h("input", { id: "key", type: "password", required: true, autocomplete: "current-password" });
  put(h("main", {},
    h("img", { class: "ears", src: "ears.svg", alt: "" }),
    h("h1", {}, "Dibs panel"),
    h("form", {
      async onsubmit(event) {
        event.preventDefault();
        problem.textContent = "";
        const given = typed.value.trim();
        try {
          await send({ do: "limits" }, given);
        } catch (e) {
          problem.textContent = problemOf(e);
          return;
        }
        key = given;
        try {
          localStorage.setItem(KEY, key);
        } catch { /* only for this visit */ }
        enter();
      },
    },
      // Password managers keep a key better with a name next to it.
      h("input", { type: "text", name: "username", value: "dibs", autocomplete: "username", hidden: true }),
      h("label", { htmlFor: "key" }, "Your key"),
      typed,
      h("button", { class: "main" }, "Open"),
      problem)));
}

if (key) enter();
else leave();
