# Stack

Machine-checked truth lives in `stack.json` (targets, forbidden deps, canonical files, required vite.config strings, exceptions). `node status.ts` audits against it. This file holds what the script can't check: reference config, the migration log, and gotchas.

## Change protocol

1. Change the target in `stack.json` (or a file in `files/`), never just one repo.
2. Add a migration row below with the steps that worked in the first repo.
3. Apply to each repo directly on main (no branches); gate on `vpr check` + `vpr build` (+ `vpr test` where it exists).
4. `node status.ts` must show the repo `in sync`; mark it in the log.
5. A deliberate deviation goes in `stack.json` `exceptions` with a reason, never silently.

Type checking and type-aware lint run on tsrs, through vite-plus (`lint.options: { typeAware: true, typeCheck: true }`). No `tsc`, `tsgo` or `oxlint-tsgolint` scripts. When a repo can't take the tsrs that vite-plus pins (netigen's `@effect/tsgo` patch), override `tsrs` forward rather than hold vite-plus back.

## Reference lint block (vite.config.ts)

Repo-specific rules go after these. Keep the shared ones identical across repos.

```ts
import ultraciteFmt from "ultracite/oxfmt";
import antiSlop from "ultracite/oxlint/anti-slop";
import core from "ultracite/oxlint/core";
import react from "ultracite/oxlint/react";
import tanstack from "ultracite/oxlint/tanstack";

fmt: { ...ultraciteFmt, ignorePatterns: [...(ultraciteFmt.ignorePatterns ?? []), "**/routeTree.gen.ts"] },
lint: {
  extends: [core, react, tanstack, antiSlop],
  ignorePatterns: [...(core.ignorePatterns ?? [])],
  jsPlugins: [{ name: "vite-plus", specifier: "vite-plus/oxlint-plugin" }],
  options: { typeAware: true, typeCheck: true },
  rules: {
    // Hoisting lets a route's `component:` sit above the component it names, and a component read `Route` declared below it.
    "func-style": ["error", "declaration", { allowArrowFunctions: true }],
    "no-use-before-define": ["error", { functions: false, variables: false }],
    "react/function-component-definition": ["error", { namedComponents: "function-declaration" }],
    // Base UI's checkbox is a span with a hidden input, so the label wraps it rather than pointing at it.
    "jsx-a11y/label-has-associated-control": ["error", { controlComponents: ["Checkbox", "Switch"], depth: 3 }],
    // `throw redirect(...)` and `throw notFound()` are how TanStack Router exits a loader.
    "typescript/only-throw-error": ["error", { allow: [{ from: "package", name: ["NotFoundError", "Redirect"], package: "@tanstack/router-core" }] }],
    "vite-plus/prefer-vite-plus-imports": "error",
  },
},
```

Repos with tests also extend `ultracite/oxlint/vitest` (after `tanstack`, before `antiSlop`) and add this override. It needs `plugins: ["vitest"]`, or oxlint silently drops its `vitest/*` rules:

```ts
overrides: [
  {
    files: ["**/*.{test,spec}.{ts,tsx}"],
    plugins: ["vitest"],
    rules: {
      // toBeTruthy/toBeFalsy accept any truthy/falsy value; assert the boolean.
      "vitest/prefer-to-be-truthy": "off",
      "vitest/prefer-to-be-falsy": "off",
      "vitest/prefer-strict-boolean-matchers": "error",
      // Vitest's expect(value, message).
      "vitest/valid-expect": ["error", { maxArgs: 2 }],
      // One behaviour may need many assertions (table-driven, end-state).
      "vitest/max-expects": "off",
      "vitest/consistent-test-it": ["error", { fn: "it", withinDescribe: "it" }],
    },
  },
],
```

`pnpm-workspace.yaml`: `catalog` holds `vite` (`npm:@voidzero-dev/vite-plus-core@<v>`) and `vite-plus`; `overrides: vite@*: "catalog:"`. No `peerDependencyRules` for `vite` since 1.7.0 (`vp migrate` deletes it: the core version matches the bundled Vite).

## Migration log

| # | Change | portfolio | tomekit | constella | type | netigen-v2 | octo |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 001 | portfolio: hand-rolled fmt + vendored anti-slop → ultracite presets | committed | — | — | — | — | — |
| 002 | vite-plus 1.1.0, ultracite 7.12.4, shared lint rules, canonical .vscode | done | done | done | paused | PR #208 (vite-plus/ultracite held, see exceptions) | — |
| 003 | tomekit/apps/docs deps: highlight/markdown 1.0, CF plugin 2.0 beta, cf beta.12 | — | done | — | — | — | — |
| 004 | type: vite → vite-plus, Biome → ultracite on oxc, TS 7, wrangler → cf (`cf migrate`) | — | — | — | paused | — | — |
| 005 | type: Tailwind → StyleX (separate; rewrites every component) | — | — | — | paused | — | — |
| 006 | cloudflare.config.ts: compat date 2026-09-16, logs-scoped observability + traces off, previewUrls/workersDev false | done | done | done | paused | — | — |
| 007 | `func-style` → `allowArrowFunctions: true` (StyleX helpers must be arrows; constella dropped 9 `eslint-disable func-style` pairs). Keep the line: deleting it restores ultracite's `"expression"`, which bans `function Button()` | done | done | done | paused | PR #208 (355 arrow components autofixed via `vp lint --fix-suggestions`) | — |
| 008 | TanStack Start 1.169.2 (first stable), router 1.170.44. No code changes: no repo used `useSession`, `.inputValidator()`, nitro-v2 plugin or a custom server entry. Vite 8 already via vite-plus | done | done | done | — | branch `chore/tanstack-start-1.169` | — |
| 009 | Trial: cf + Workers Builds → Void 1.1.11 direct-to-Cloudflare, deployed by a GitHub Action. Void hardcodes the TanStack Start entry, so a custom `src/server.ts` is dropped (tomekit lost `Accept: text/markdown`). Roll out only if the trial holds | todo | done, deploying from CI (no-bindings deploy bug: voidzero-dev/void#457) | todo | — | — | done; rate limit never 429s on Void (open) |
| 010 | octo joins the stack: wrangler → vite-plus 1.1.0, ultracite 7.12.4, TS 7, canonical .vscode, Void 1.1.11 (`src/index.ts` Hono app → `routes/` + `middleware/`) | — | — | — | — | — | done; rate limit never 429s on Void (open) |
| 011 | zod 4.6.7 (fixes the oversized-collection memory advisory, <4.6.6). Pinned transitive copies need `zod@<4.6.6: ^4.6.7` overrides | done (da2b9ab) | done (c1d6b98) | done (5a057e1) | — | PR (zod) | done (f53cf72) |
| 012 | vite-plus 1.5.0 (Vitest 5.1.0, Oxlint 1.91.0, Oxfmt 0.76.0; fixes the ≤1.0.0 dev-server and <5.0.5 Vitest advisories). New `react/purity` errors on `new Date()` during render: read the clock in the route loader. New `react/immutability` errors on a `let` reassigned inside an effect's closure: cancel with an AbortController (Constella sidebar/chart fixed upstream, 43563f9) | todo | done via 013 | todo | — | PR (vite-plus) | todo |
| 013 | vite-plus 1.7.0: type-aware lint + typecheck on tsrs (replaces oxlint-tsgolint, no config change). `vite` alias is now `@voidzero-dev/vite-plus-core@8.3.8000` (core version encodes Vite). Steps: `vp upgrade`, `vp install` (migrate needs the old lockfile installed), `vp migrate --no-interactive --no-agent --no-editor --no-hooks`, `vp fmt` (Oxfmt 0.79), `vpr check`. tomekit `vp lint` 1.10 s → 0.45 s, constella 4.2 s → 1.2 s. Then drop the stale vite-plus 1.1.0 `minimumReleaseAgeExclude` rows. Supersedes 012 | done (23e2d21) | done | done (c4d4c32, 80462e2) | — | waiting (user's call, 2026-11-19): stay on 1.5.0 until an `@effect/tsgo` release supports tsrs `7.1.0-beta.tsrs2` (0.70.0 doesn't); then redo 013 off origin/main via PR. No wrapper | done (575f60f, deployed) |
| 014 | vite-plus 1.9.0 (core 8.4.0, Oxlint 1.96, Oxfmt 0.81, tsrs 7.1.0-beta.tsrs7, Vitest 5.1.2). Catalog gets `vitest: 5.1.2` + `vitest@*: "catalog:"` override (vp migrate adds them). `@oxlint/plugins` 1.96 splits `ESTree.Property` into `ObjectProperty \| ObjectMethodProperty`: widen custom-rule helpers typed `ObjectProperty`. Not 1.10.0 in netigen: no `@effect/tsgo` supports Oxlint 1.97 / tsrs 7.1.0-rc.1 yet (0.76.0 tops out at 1.96 / beta.tsrs9) | via 015 | via 015 | via 015 | — | done (PR #1091) | via 015 |
| 015 | vite-plus 1.10.0 (core 8.4.2000, Oxlint 1.97, Oxfmt 0.82, tsrs 7.1.0-rc.1, Vitest 5.1.2). Steps: `vp install`, `vp migrate --no-interactive --no-agent --no-editor --no-hooks`, `vp fmt`, `vpr check`, `vpr build`, `vpr test`. netigen: `@effect/tsgo` 0.76.2 + override `tsrs: 7.1.0-rc.2`; tsrs rc.2 flags zod refine `message` (use `error`). Supersedes 014 | done (99d6ad7) | done (81e41e8) | done (dd4f2473) | — | done (PR #1094) | done (5c0b44f) |
| 016 | ultracite 8.3.2 (anti-slop now ships `require-readable-spacing`, `no-array-filter-map`, `no-reduce-accumulator-copy`; core/react defaults changed) + `ultracite/oxlint/vitest` with the reference override in every repo with tests (status.ts flags a repo with tests but no preset). Steps: bump, `vp lint --fix`, `vp lint --fix-suggestions`, `vp fmt`, wrap tests in `describe`, `vpr check`, `vpr test`, `vpr build`. `require-readable-spacing` crashes oxlint 1.97 on `declare module` (oxc#30960): off for those files only, with a drop-when comment | done (3ddf079, 19c214b) | done (1458dd7, 7039b9d, d4cefd3) | done (c8d87e98, 483e3319) | — | done (PR #1095) | done (1fcb1f3) |
| 017 | TanStack Start 1.170.1 / router 1.171.0 / Query 5.108.7 / highlight 1.2.12 / markdown 1.2.1 / intent 0.5.7, `cf` 1.0.0 + `@cloudflare/vite-plugin` 2.0.1 (stable; not in Void repos, Void bundles its own), Base UI 1.9.0, StyleX 0.19.2, plugin-react 6.3.1, React 19.3.1 (netigen stays 19.2), `@types/node` 26.6.11. `cf` 1.0.0 needs excludes for its Dec 8–9 deps (see Gotchas) | done (046abd0) | done (970804b) | done (e827bc45) | — | done (PR #1096) | n/a (nothing tracked to bump) |
| 018 | `@cloudflare/vite-plugin` 2.0.2 (pulls `@cloudflare/config` 1.1.0, miniflare/workerd 1208). Same-day release: release-age excludes for it and its fresh deps; pnpm merges them as `a \|\| b` and adds the workerd platform packages itself | done | n/a (Void) | done | — | n/a (no Cloudflare) | n/a (Void) |
| 019 | vite-plus 1.11.1 (core 8.4.4001, Oxlint 1.98, Oxfmt 0.83) + pnpm override `tsrs: 7.1.0` (vite-plus pins rc.5; stable bindings need no excludes), TS 7.1.2, ultracite 8.4.0 (needs a release-age exclude while fresh), `cf` 1.2.0 + `@cloudflare/vite-plugin` 2.2.0 (then `vp dedupe`, drop the 018 excludes), Base UI 1.10.0, markdown 1.2.3, Query 5.108.9, `@types/node` 26.6.12, `@types/react` 19.3.4. Steps: bump, `vp install`, `vp migrate --no-interactive --no-agent --no-editor --no-hooks`, `vp fmt`, `vpr check`, `vpr build`. portfolio only: tomekit 0.11, react-hotkeys 1.0 (`useHotkeySequences` → `useHotkeys` with `hotkey: [...]`, step type `HotkeyChord`) | done (PR #7, 3827d7d) | done (8d1c653; void 1.18.1, changesets 3.2/changelog-github 2.0, fast-check held on 4) | done (c3008c76; held `@ui-sdk/*` beta.24, beta.26 fails 20 tests and changes `CommandItem.onSelect`; torph 0.1.4, 0.2 breaks the trace test) | — | done (PR #1317, 800ed92a; `@effect/tsgo` 0.79.0 takes tsrs 7.1.0) | done (b9845ed; void 1.18.1, node-html-parser 9, oxc#30960 override dropped) |

`done` = pushed to main (2026-10-08). `paused` = type is out of `stack.json` until the user picks it back up; re-add it to `repos` to resume.

Open items:

- tomekit (user will fix): `packages/tomekit/test/vite.test.ts` file-watcher tests flaky, 1–4 random failures per run, alone or in `vpr test`.
  - Seen failing: "serves tomekit/content to the browser bundle again after content changes", "rewrites types after a change, before anything imports the content", "reruns a loader when a file it watches changes", "reloads for a new file and reruns only what changed", "shows broken files in the error overlay", "reloads the browser when content changes, even though only server code imports it", "ignores changes to files outside the collection".
  - Pre-existing: reproduced on 445e3ab (before the sync, vite-plus 1.0.0, vitest 5.0.1). Not caused by vite-plus 1.1.0 / vitest 5.0.3.
  - Repro: `cd packages/tomekit && for i in 1 2 3; do vp test run test/vite.test.ts | rg "Tests "; done`
  - Likely cause: timing between fs writes and the watcher/HMR assertions (all failing tests mutate files and wait for a reload).
- tomekit `apps/docs` deploys with Void (trial, migration 009), so `void.config.ts` replaces `cloudflare.config.ts` and Void bundles its own `@cloudflare/vite-plugin` (^1.64). A direct 2.0 beta would clash.
- portfolio dropped 3 vendored rules ultracite doesn't ship: `no-array-filter-map`, `no-reduce-accumulator-copy`, `require-readable-spacing`.
- vite-plus 1.1.0 was <24h old: pnpm wrote `minimumReleaseAgeExclude` entries (kept by user choice). Pinned ones the lockfile has moved past show up in status.ts as stale; delete them then.

## Gotchas

- `vp migrate` (1.7.0) blocks with "Cannot determine the original Vitest version" until the old lockfile is installed: `vp install` first. It also rewrites `from "vite"` → `"vite-plus"` in standalone examples that don't depend on vite-plus; revert those (tomekit `examples/`).
- Read the vite-plus release notes before bumping it: it pins Vite/Vitest/Oxlint/Oxfmt. Match catalog `vitest`/`@vitest/*` to its bundled Vitest, and run `vp fmt` after (new oxfmt reformats). 1.1.0 bundles Vite 8.3.3, Vitest 5.0.3, Oxlint 1.87.0, Oxfmt 0.72.0.

- netigen-v2: `@effect/tsgo` patches oxlint in `prepare`. It refuses an oxlint it doesn't know (0.48.1: ≤1.86; 0.67.5: 1.88–1.92, see its README's "Supported Package Versions"), and lint then fails with `Unknown plugin: 'effecttsgo'`. Check its support before bumping vite-plus or ultracite there; rerun `vpr prepare` after any install. Since vite-plus 1.7.0 it must also support the pinned tsrs (`7.1.0-beta.tsrs2`; tsgo 0.70.0 knows only `0.25.0-ts7.1.0-beta`), and `--oxlint` patching needs `oxlint-tsgolint`, which 1.7.0 no longer installs. `vp exec effect-tsgo --tsrs-lint vp lint` runs but reads rule config from tsconfig, so `unstable-api-usage: off` must move there.
- `vp migrate` sets catalog `vite-plus`/`vite` and the lockfile to the **global** vp version, not the one you put in the catalog. To land on an older release, fix the catalog after migrate and `git checkout pnpm-lock.yaml` + `vp install` (2026-12-09: global 1.10.0 rewrote netigen's 1.9.0). Check `@effect/tsgo` support with `npm pack @effect/tsgo@<v>` and grep `dist/effect-tsgo.cjs` for `"1.9x.0"` / `"7.1.0-…"`; its `latest` dist-tag lags (0.74.2 while 0.76.0 was out).
- tomekit: `vp migrate` (1.10.0) again rewrote `examples/*/vite.config.ts` to import from `vite-plus`; revert them. Its watcher tests (`test/vite.test.ts`, `test/cli.test.ts`) fail 3–5 per run on both 1.7.0 and 1.10.0, so they say nothing about a bump.
- netigen-v2: when `@effect/tsgo` supports a newer tsrs than vite-plus pins, a pnpm override `tsrs: <v>` (plus `minimumReleaseAgeExclude` rows for `tsrs` and its 8 `@tsrs/*` bindings) moves vite-plus onto it; drop it once vite-plus pins that version. tsrs rc.2 adds `no-deprecated` hits (zod refine `message` → `error`).
- An oxlint override with `vitest/*` (or any plugin's) rules needs `plugins: ["vitest"]` in that override; without it oxlint drops the rules silently and the preset's values win. Check with `vp lint --print-config <file>`.
- Order matters when adopting `ultracite/oxlint/vitest`: land the override first, then `--fix`. With the preset alone, `--fix` turns `toBe(true)` into `toBeTruthy()` (weaker).
- `vitest/consistent-test-it` autofix renames `test(` to `it(` and drops `test` from the import without adding `it`; add `it` to the `vite-plus/test` import after.
- pnpm's release-age gate can resolve an exact pin to an *older* version without erroring: `cf: 1.0.0` installed `1.0.0-beta.12` (then `cf build` says the plugin "does not include the cf delegate"). After a bump, compare each importer's `specifier` with its resolved `version` in pnpm-lock.yaml. Fix: add the package and its fresh deps to `minimumReleaseAgeExclude` (cf 1.0.0: `@cloudflare/config`, `@cloudflare/runtime-types`, `@cloudflare/build-output-utils`, `miniflare`, `workerd`), then `vp remove cf && vp add -D cf@1.0.0`; a plain `vp install` keeps the old lock entry.
- `cf` 1.0.0 writes build output to `.cloudflare/output/v1/...` (was `v0`). `cf deploy --dry-run` builds and checks without deploying.
- `vp update "@tanstack/*"` also moves unlisted siblings (constella's `@tanstack/charts`), so registry items that list versions need the same bump (`check-registry.ts` catches it).
- `react/function-component-definition` rewrites are suggestion fixes: `vpr fix` skips them; use `vp lint --fix-suggestions`.
- `@cloudflare/vite-plugin` 2.0 beta: `experimental.newConfig` is gone (the cloudflare.config.ts behavior is default). Drop the flag.
- ultracite core autofix adds `async` to promise-returning arrows, then `require-await` fires. Write `async () => await fn()`.
- ultracite autofix rewrites `getElementById(id)` → `querySelector(`#${id}`)`, which returns `Element` and breaks on ids starting with a digit. Use `querySelector(`#${CSS.escape(id)}`)` + `instanceof HTMLElement`.
- `unicorn/prefer-number-coercion` is wrong for CSS lengths: disable inline with `-- \`Number("4px")\` is NaN`.
- React Compiler can't lower `??=` or `import()` inside a component/hook; move them to a module-level function.
- Before `cf` 1.0.0, `defineConfig` was untyped (`@cloudflare/config/public` wasn't installed); 1.0.0 types it and typecheck rejects bad keys. The resolved config is in `.cloudflare/output/v1/workers/default/worker.config.json` after a build; check it there.
- Phosphor bare icon names are deprecated; import `<Name>Icon` from the same path.
- `jsx-a11y/anchor-has-content` can't see children inside a `{...props}` spread; destructure `children` and render it.
- Security sweep: `vp pm audit` is the source of truth (Dependabot is off in octo/portfolio). `vp update <pkg>` touches only direct deps; transitives need `vp update <pkg> -- --depth 100`. Exact pins inside tracked packages (miniflare undici/sharp, `@cloudflare/config` zod, void's undici/zod/minimatch, ts-morph minimatch 10, `@esbuild-kit/core-utils` esbuild 0.18) need narrow `parent>pkg` overrides in pnpm-workspace.yaml. shadcn ≥4.23.0 drops `@modelcontextprotocol/sdk` and with it hono/express/qs.
- portfolio `workers-og` inlines satori 0.15 (GHSA-wx4j-mvgx-mqwp); an override can't fix bundled code. Replace `workers-og` to clear it.
- `vp --version` prints the tsrs that vite-plus's package.json asks for, not the installed one, so it hides a `tsrs` override. Check with `node_modules/.pnpm/@tsrs+darwin-arm64@<v>/node_modules/@tsrs/darwin-arm64/tsrs --version`.
- Bumping `cf` (`^` ranges) keeps its old locked `@cloudflare/config`/miniflare/workerd beside the vite-plugin's exact pins. Run `vp dedupe` after a Cloudflare bump.
- ultracite 8.4.0 adds autofixable `jsdoc/require-hyphen-before-param-description` (`@param x - …`) and `vitest/padding-around-expect-groups`: `vp lint --fix`.
- oxc#30960 (`require-readable-spacing` crash on `declare module`) is fixed in oxlint 1.98 (vite-plus 1.11.1): drop the per-file override.
- Void ≥1.18 builds to `.cloudflare/`: add it to `.gitignore`. A fresh octo checkout needs `vp exec void prepare` before `vpr check`; a fresh tomekit worktree needs `vpr build` before `vpr check`.
- tomekit: fast-check 5 breaks `@tanstack/oracles` 0.0.7 (peers `^4`); stay on 4.x until oracles supports 5.
- Inline disables use `// oxlint-disable-next-line <rule> -- <why>`.
- `vp lint` output: one `path:line:col: error rule(name): msg` per line. Count by rule with `rg -o '[a-z-]+\([a-z0-9/_-]+\):'`.
- tomekit `packages/tomekit/test/vite.test.ts` file-watcher tests are flaky (1–4 random failures per run), already on the pre-sync commit with vite-plus 1.0.0. Not a stack regression; don't chase it during a migration.
- Void bundles its own `hono`. An app on a different `hono` gets two copies and `instanceof HTTPException` fails; match the app's `hono` to Void's.
- Void has no `onError`/`notFound` hook: errors and unmatched routes come back as Hono's plain text. Rewrite them in the first `middleware/` file after `await next()` (octo `middleware/00.errors.ts`).
- `void init --github` without a TTY fails with "No Void platform connected" unless `.void/project.json` has `{"platform":"cloudflare"}`. It also adds `.claude/skills` symlinks and duplicate `.gitignore` lines; drop them.
- `void deploy` in CI with a scoped token fails with "Cloudflare authentication is required": with no pinned account it runs `wrangler whoami`, which can't list accounts. Pin `cloudflare.account_id` in `void.config.ts`.
- `void migrate` copies `main` and `$schema` from wrangler.jsonc into `void.config.ts`; delete both (Void owns the entry).
- ultracite autofix rewrites `getAttribute("data-x")` → `dataset.x`, which node-html-parser elements lack. Turn off `unicorn/prefer-dom-node-dataset` there.
