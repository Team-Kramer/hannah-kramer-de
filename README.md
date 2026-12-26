# hannah-kramer.de

Hannah's public Visitenkarte + honeypot for child-education game lovers.
Zero hosting cost: a static SvelteKit site on **GitHub Pages** wrapping the
ported **Godot 4.4** game *Hannahs Lichtwald* (served at `/spiel/engine/`).

## Structure

| Path | What |
|---|---|
| `src/` | SvelteKit app (hero → profile → blog → game showcase) |
| `game/` | Ported GodotProjectZero (code kept, assets stripped to placeholders) |
| `static/` | CNAME, favicon |
| `tests/` | vitest + Testing Library (tokens, smoke) |
| `scripts/sync-tokens.mjs` | Warn-only diff of `src/app.css` vs `design.md` |

## Develop

```bash
pnpm install
pnpm dev        # SvelteKit + fresh Godot export at http://127.0.0.1:5180
pnpm check      # svelte-check
pnpm test       # vitest
pnpm build      # prerender → build/
pnpm sync-tokens
```

The dev server uses **5180** and `pnpm preview` uses **4180**, both with strict
port binding. They do not overlap Julia/FRILIV (5173/8000) or Image Create Graph
(5181/8011; Docker web 8086). An occupied port is an error, not an automatic shift.

The public UI shares Julia's glass-panel, interaction, focus, and navigation
patterns, adapted to Lichtwald's indigo/cream/gold palette and 56px touch targets.
Navigation is available on mobile, with active-page labels and a skip link.
Reduced transparency and unsupported backdrop filtering use opaque surfaces.

## Deploy

Push to `main`. The `pages.yml` workflow: pnpm install → check → test → build →
Godot headless Web export → stage the export
at `build/spiel/engine/` → deploy to GitHub Pages.

Pages source must be **GitHub Actions** (build type: workflow).

## Plans

- [PLAN_STATIC_HOMEPAGE.md](./PLAN_STATIC_HOMEPAGE.md) — restart from Phase 1 and verify the site/CI baseline.
- [PLAN_GODOT_ASSET_STRIP.md](./PLAN_GODOT_ASSET_STRIP.md) — checklist to audit the existing stripped engine.
- [PLAN_GODOT_REBUILD.md](./PLAN_GODOT_REBUILD.md) — checklist to rebuild the engine with Lichtwald content.
- [PLAN_GODOT_REBUILD_V2.md](./PLAN_GODOT_REBUILD_V2.md) — integrated JSON/runtime/workbench direction; some progress markers predate the implementation.
- Execution plan: `family-orga/hannah-kramer-de/PLAN.md`.

## Rewrite checkpoint — 2026-12-26

- **Homepage:** static SvelteKit replacement, profile, blog, mission previews,
  guide, legal pages, engine embedding, and IndexedDB resume/share support exist.
  The shared glass material/navigation refinement is implemented locally.
  Homepage illustrations are still explicit SVG placeholders; final artwork,
  Lighthouse thresholds, and full child-facing QA remain.
- **Integrated game:** `game/content/active/` is the versioned Lichtwald JSON
  package. `RuleBridge` and `StoryRun` connect story choices/dialogue to shared
  resources, relationships, community progression, and persisted story state.
  The main scene opens `story_mission_spielplatz` automatically.
  The Web export now explicitly includes the active JSON package, and the
  bridge discovers its manifest through Godot's virtual filesystem rather
  than a globalized host directory. Without both, local headless tests passed
  but the browser fell back to the legacy world with no active story.
  The player now enters `lichtwald_world.tscn`: a responsive clearing, diary,
  inventory, community and inline story surface with cream panels over a forest.
- **Playable resource loop:** gather wood [1], gather stones [2], then craft
  ten light drops [3] from two wood and one stone. Costs, caps, story choices
  and rewards operate on the same saved resources. Tab/arrows/Enter operate
  the controls; unavailable choices do not trap keyboard focus.
- **Entry cutover:** old Mission 01 URLs are aliases of the integrated world,
  not a second economy. The embed forwards shared snapshots and resumes the
  shared save. Original legacy scenes/mechanics remain in source, but their
  tabs, footer and story overlay are absent from the normal player surface.
- **Artwork:** the active asset catalog is still marked `placeholder`; the
  prompt tracker reports one candidate generated and none integrated. Local
  reference images in `docs/` are not automatically shipped game assets.
  The forest clearing is explicitly copied as a temporary location reference;
  five authored vector icons make the current resources readable. Final scene
  and character illustrations still require review and integration.
  Use fixed character/style references in Image Create Graph, then review and
  explicitly update each catalog `imagePath` and provenance.
- **Validation:** frontend check/test/static build and the StoryRun,
  RuleBridge, and content-reset headless tests pass locally. The fresh Web
  export is served by `pnpm dev`. `test_lichtwald_world.gd` verifies gathering,
  crafting, resource-gated story choices, capacity, keyboard focus, shared
  rewards and older-save resume, and runs in Pages CI. The missing friendship
  regression in the legacy Mission suite is repaired. RuleBridge's older
  harness still reports a shutdown resource-leak diagnostic.
  Real Chromium input verification reaches the good outcome and reloads it
  without replaying rewards; see the [evolution screenshots](./docs/lichtwald-evolution/).
