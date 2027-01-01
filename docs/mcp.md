# Refit MCP server — control the app from any AI agent

Refit embeds an MCP server (streamable HTTP) inside the running app. Any MCP-capable agent — Claude Code, Codex, Cursor, your own scripts — can read and write everything in the app over your local network: habits, water, nutrition, weight, steps, mood/sleep, assessments, measurements, goals, profile, backup.

The same 24 actions also power the in-app assistant. One registry, two front-ends — behavior can never drift between them.

## Connect

1. In Refit: **Tools → AI → Embedded MCP server** → switch on.
2. Copy the **Server URL** (e.g. `http://192.168.1.20:8787/mcp`) and the **pairing token**.
3. Point your agent at it.

**Claude Code:**

```bash
claude mcp add --transport http refit http://192.168.1.20:8787/mcp \
  --header "Authorization: Bearer <pairing-token>"
```

**Codex / other MCP clients:** add a streamable-HTTP server with the same URL and `Authorization: Bearer <token>` header.

The server speaks JSON-RPC 2.0 over POST `/mcp` and negotiates protocol versions `2025-06-18`, `2025-03-26`, or `2024-11-05`. Notifications get a bare `202`; batches are supported.

## Security model — read before enabling

- **Off by default.** Nothing listens until you flip the switch.
- **Bearer token required** on every request; generated randomly (128-bit) and shown in settings. Regenerate any time — old copies stop working immediately.
- **LAN exposure.** The server binds all interfaces so your desktop can reach your phone. Anyone on the same network with the token can read and modify your data. Don't enable it on public Wi-Fi; disable it when you're done.
- The token is stored in plain app preferences (it *is* the credential — like a password in a config file). The Anthropic key for the in-app assistant is separate and lives in secure storage.
- The server only runs while the app is alive; backgrounding/killing the app closes it.

## Tool reference

Dates are `YYYY-MM-DD` and default to today. Habits are referenced by id or name (exact or partial match — ambiguous matches return an `AMBIGUOUS` error listing candidates). Logging nutrition/weight/steps for a date no week covers auto-creates a Sunday-aligned fitness week. Writes are upserts — safe to retry.

| Tool | What it does | Required args |
| --- | --- | --- |
| `get_today_overview` | Habits + completion, water total/goal/entries, mood/sleep, fitness for a date | — |
| `list_habits` | All habits with streaks and order | — |
| `add_habit` | Create a habit | `name` |
| `rename_habit` | Rename a habit | `habit`, `new_name` |
| `delete_habit` | Delete a habit and all entries | `habit` |
| `reorder_habits` | Set display order of every habit | `ordered_habits` |
| `set_habit_completion` | Mark done/not-done on a date (explicit, idempotent) | `habit`, `completed` |
| `log_mood_sleep` | Save mood (1–5) and sleep hours | `mood`, `sleep_hours` |
| `list_fitness_weeks` | All weeks with start/end dates | — |
| `get_week_details` | Nutrition, weights, steps, assessment, measurements for a week | — |
| `create_fitness_week` | Create a week starting on a date | — |
| `delete_fitness_week` | Delete a week and its data | `week_id` |
| `log_nutrition` | Calories/protein/carbs/fat for a date | `calories`, `protein`, `carbs`, `fat` |
| `set_macro_targets` | Update macro targets | `calories`, `protein`, `carbs`, `fat` |
| `log_weight` | Weight in kg for a date | `weight_kg` |
| `log_steps` | Step count for a date | `steps` |
| `set_step_goal` | Update daily step goal | `steps` |
| `save_weekly_assessment` | Weekly check-in (commitments, progress, fatigue) | `week_id`, …assessment fields |
| `save_body_measurements` | Chest/calves/waist/glutes/arm/thigh in cm | `week_id`, …measurements |
| `add_water` | Log water in ml (writes to Apple Health on iOS, reschedules reminders) | `amount_ml` |
| `remove_water_entry` | Delete one water entry | `entry_id` |
| `set_water_goal` | Update daily water goal | `goal_ml` |
| `get_profile` | Name, gender, age, height, weight | — |
| `update_profile` | Update any profile fields | — |
| `export_backup` | Full JSON backup document | — |

## Errors

Every failure shares one shape — `{"code": "...", "message": "..."}` — delivered as an MCP `isError` tool result:

- `VALIDATION_ERROR` — missing/unknown/ill-typed arguments, out-of-range values, bad date format
- `NOT_FOUND` — no such habit/week/entry
- `AMBIGUOUS` — a habit name matches several habits (candidates listed)
- `INTERNAL` — unexpected failure

## Example session

```
You:    I went to the gym, drank 500ml, weighed 82.5kg.
Agent:  set_habit_completion {habit: "gym", completed: true}
        add_water {amount_ml: 500}
        log_weight {weight_kg: 82.5}
        → all three confirmed, water total 1250/2500ml, new week auto-created.
```
