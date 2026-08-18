# kenalDekat

Game kartu pertanyaan buat deep talk — satu room bisa sampai **35 pemain**.
Inspired by kenallebih.com.

## Tech stack

| Layer | Choice |
| --- | --- |
| Framework | Next.js 16 (App Router) + React 19 + TypeScript |
| Styling | Tailwind CSS v4 (CSS-first tokens in `src/app/globals.css`) |
| Animation | Motion (Framer Motion) — 3D card flip & swipe |
| State | Zustand |
| Realtime / DB | Supabase |
| Deploy | Vercel |

## Getting started

```bash
npm install
cp .env.example .env.local   # fill in Supabase keys (Step 2)
npm run dev                  # http://localhost:3000
```

Other scripts: `npm run build`, `npm run start`, `npm run lint`.

## Design tokens

Tailwind v4 has no `tailwind.config.ts` — the palette lives in the `@theme`
block of `src/app/globals.css`.

**Raw scales**

| Token | Hex | Use |
| --- | --- | --- |
| `brand-500` | `#F27322` | Primary accent, buttons, the game card |
| `navy-900` | `#021631` | Headline/body text, alternate dark theme |
| `aqua-500` | `#3BB9D1` | Secondary buttons ("Gabung Room") |
| `cream-100` | `#FEF9E7` | App background (default ground) |
| `cat-*` | — | One hue per question category |

**Semantic tokens** (`bg-background`, `text-foreground`, `bg-primary`,
`bg-secondary`, `bg-surface`, `text-muted`, `border-border`) resolve through
CSS variables, so the whole app re-themes by setting `data-theme` on `<html>`:

- default → cream background (matches the live reference site)
- `data-theme="navy"` → navy background (the palette from the written spec)

**Typography** — `Baloo 2` for display/headers (`font-display`), `Plus Jakarta
Sans` for body (`font-sans`).

**Breakpoints** — mobile-first, Tailwind defaults plus `xs` at `380px`.

## Supabase setup

1. Create a project at [supabase.com](https://supabase.com).
2. **Authentication → Sign In / Providers → Anonymous sign-ins: enable.**
   Every player is an anonymous Supabase user; `auth.uid()` is what the RLS
   policies key on, so nothing works without this.
3. Run `supabase/migrations/0001_init.sql` in the SQL Editor (or
   `supabase db push` with the CLI).
4. Copy the project URL and anon key into `.env.local`:

   ```
   NEXT_PUBLIC_SUPABASE_URL=https://<project>.supabase.co
   NEXT_PUBLIC_SUPABASE_ANON_KEY=<anon key>
   ```

### Data model

| Table | Purpose |
| --- | --- |
| `rooms` | Code, host, status, admin settings, and the live game state (`deck`, `card_index`, `turn_index`, `is_revealed`) |
| `players` | One row per participant, `seat` fixes the turn order, capped at 35 by a database trigger |

Questions are **not** stored in Postgres. All 216 live in
`src/data/questions.json`, and the room stores only the shuffled list of
question ids — so a deck sync is a short array of strings instead of kilobytes
of text, and the question bank can be edited without a migration.

Rows are never inserted directly. Everything that must be atomic or checked
server-side goes through `SECURITY DEFINER` functions: `create_room`,
`join_room`, `start_game`, `reveal_card`, `advance_card`, `leave_room`,
`kick_player`. RLS then restricts reads to room members, settings edits to the
host, and profile edits to the player themselves.

Schema tests live in `supabase/tests/` — see the README there.

## Deploying to Vercel

```bash
npm i -g vercel
vercel link          # or: import the GitHub repo at vercel.com/new
vercel env add NEXT_PUBLIC_SUPABASE_URL
vercel env add NEXT_PUBLIC_SUPABASE_ANON_KEY
vercel --prod
```

No `vercel.json` is needed — Vercel detects Next.js and builds with
`npm run build`. Set both env vars for the Production, Preview, and Development
environments, then redeploy so the build picks them up.

## Question bank

`src/data/questions.json` — 216 Indonesian questions, ids stable so a deck
saved mid-game keeps working after an edit.

| Category | Id prefix | Count |
| --- | --- | --- |
| Pengalaman | `pgl-` | 42 |
| Profil & Hal Unik | `prf-` | 42 |
| Cita-cita & Harapan | `cta-` | 42 |
| Deep Talk | `dep-` | 45 |
| Ice Breaker | `ice-` | 45 |

Helpers in `src/data/questions.ts`: `questionsInCategories()`, `buildDeck()`
(shuffle + apply the admin's card limit), and `getQuestion()` for the id
lookup the game screen uses.

## Folder structure

```
src/
  app/            App Router routes + globals.css
  components/
    layout/       Header, footer, nav shell
    ui/           Buttons, inputs, primitives
    lobby/        Waiting room, player grid, admin settings
    game/         Card stack, flip/swipe animation, turn HUD
  data/           categories.ts, questions.json (216 questions), questions.ts
  lib/            utils, constants, supabase clients
  store/          Zustand stores
  types/          Shared TypeScript types
scripts/          Dev helpers (screenshot capture)
supabase/
  migrations/     Schema, RLS policies, RPCs
  tests/          SQL test suite for the schema
```

## Build progress

- [x] **Step 1** — Project setup, Tailwind palette, folder structure
- [x] **Step 2** — Supabase schema + 216-question seed data
- [ ] **Step 3** — Landing page, lobby, 3D flip card UI
- [ ] **Step 4** — Multiplayer game logic & admin config
