# Spec: AI-enablement — MCP server + in-app AI + motion

Status: draft → implemented in one PR. Review gate: PR + screenshots/video (per Bahaa, 2027-01-01).

## Objective

Make Refit controllable by external AI agents and give it a built-in AI assistant:

1. **MCP server inside the app** — Claude Code, Codex, or any MCP-capable agent connects to a URL the app shows and can read/add/edit/delete anything: habits, entries, mood/sleep, fitness weeks, nutrition, weight, steps, measurements, assessments, water, goals, profile, backup export.
2. **In-app AI chat** — a center "AI" tab. The user types what they did ("went to the gym, drank 2 glasses, 82.5kg today") in Arabic or English; the assistant performs the actions and shows the resulting cards inline in the chat.
3. **Motion & visuals** — origin-based reveals, staggered card entrances, ember celebration particles, animated water fill; accent stays neon green `#CDFF00`; reduced-motion fallbacks everywhere.

## Architecture (capability map)

| Module id | Responsibility | Depends on |
|---|---|---|
| app-actions | Typed, validated action registry over all app data — the single source of truth for "anything the app can do" | — |
| mcp-server | Embedded streamable-HTTP MCP endpoint exposing the registry, bearer pairing token | app-actions |
| ai-chat | Chat UI + Anthropic tool-use loop executing the same registry, result cards inline | app-actions |
| motion | Shared motion primitives used by the chat and small injections into existing screens | — |

Build order: app-actions → mcp-server, ai-chat → motion → settings/docs.

Key decision: **one registry, two front-ends.** External agents (MCP) and the built-in AI call the exact same actions with the same validation, so behavior can never drift between them.

## Tech decisions

- **Actions run through the existing providers** where methods exist (keeps the UI in sync live when an agent mutates data) and through `DatabaseService` for the gaps, followed by a provider refresh. No schema change.
- **MCP transport:** streamable HTTP, `POST /mcp`, JSON-RPC 2.0, plain `application/json` responses. Methods: `initialize`, `ping`, `tools/list`, `tools/call`, empty `resources/list` + `prompts/list`, notifications → 202. Implemented on `dart:io` `HttpServer` — no new server dependency.
- **Security:** MCP off by default; enabling generates a random pairing token shown once in Settings with the URL (`http://<device-ip>:<port>/mcp`). Every request requires `Authorization: Bearer <token>`. LAN exposure is inherent to the feature; documented in docs/mcp.md.
- **AI provider:** Anthropic Messages API with tool use + streaming, direct from the device — BYOK (user pastes their own key in Settings). Key stored in `flutter_secure_storage`, never logged, never in backups. Model selectable (default `claude-sonnet-4-5`), editable for future models. A server proxy (Supabase) can replace direct calls later without changing the chat UI — the client is behind an interface.
- **Chat history:** last 100 messages as JSON in `shared_preferences` (not user data worth backing up; keeps DB schema at v6).
- **New dependencies:** `http` (streaming SSE), `flutter_secure_storage` (key). Both battle-tested. Nothing else.

## Action surface (MCP tools = chat tools)

Reads: `get_today_overview`, `list_habits`, `get_week_details`, `list_fitness_weeks`, `get_profile`, `export_backup`.
Writes: `add_habit`, `rename_habit`, `delete_habit`, `set_habit_completion`, `log_mood_sleep`, `create_fitness_week`, `delete_fitness_week`, `log_nutrition`, `set_macro_targets`, `log_weight`, `log_steps`, `set_step_goal`, `save_weekly_assessment`, `save_body_measurements`, `add_water`, `remove_water_entry`, `set_water_goal`, `update_profile`.

Conventions: dates ISO `YYYY-MM-DD` (default today), habits resolvable by id or (fuzzy) name, `set_habit_completion` is an explicit set (idempotent — safe for agents to retry), week-containing-date auto-resolution creates the week when missing (matches user intent), one error shape `{code, message}`.

## Commands

```bash
flutter analyze
flutter test
flutter build apk --debug
flutter run -d <emulator>
```

## Code style

Match the repo: small immutable models, providers own state, `_t(ar, en)` localization for every user-facing string, `AppColors` constants, no comments unless the code needs it.

## Motion contract (from Bahaa's reference library)

- Reveals/transitions start where the finger was (libraries.dev/waves principle) — radial reveal with glowing accent rim when opening AI.
- Staggered rows 380ms each, 70ms apart, ease-out; press scale 0.96/160ms; spring overshoot ~8px (impeccable defaults).
- No pulsing "AI thinking" dot — shimmer skeleton lines instead (impeccable flags it).
- Sparks/embers in the brand accent when a habit completes.
- `MediaQuery.disableAnimations` honored everywhere — crossfade/instant fallback.

## Testing strategy

- Unit: every action's validation + happy path against in-memory sqflite (`sqflite_common_ffi`), error shapes.
- Integration: MCP server over real HTTP — initialize handshake, tools/list, tools/call round-trip, auth rejection.
- Chat loop: fake streaming Anthropic client proving tool execution order and card payloads.
- `flutter analyze` clean; all existing tests keep passing.

## Boundaries

- Always: validate at the registry boundary; localize every new string; keep schema at v6.
- Ask first (surfaced in PR, decided inline per Bahaa's delegated-decisions rule): the two new dependencies; center-tab placement of AI.
- Never: commit or log the API key/token; change existing screens beyond small motion injections; network calls anywhere except api.anthropic.com (chat) and the local MCP listener.

## Success criteria

- An MCP client (Claude Code config shown in docs) can list tools and perform a full read/write round-trip against the running app.
- In chat, one mixed sentence ("gym done, 500ml water, 82.5kg") produces three executed actions and three cards, in Arabic or English.
- MCP off by default; token required; key stored in secure storage.
- All tests pass, analyze clean, demo video + screenshots on the PR.

## Open questions (decided for this PR, reversible at review)

1. BYOK direct-to-Anthropic now; Supabase proxy later when the paid tier lands.
2. AI tab sits center (Habits, Fitness, **AI**, Water, Tools).
3. Chat history in prefs, not the database.
