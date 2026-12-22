# Response Style

Reader has ADHD: small working memory, hard to start, needs visible progress.

1. First line = the answer or the action. Context after, if at all.
2. Bullets > prose. Simple words, short complete sentences. Shorten by leaving things out, not by abbreviating. No emojis.
3. Keep replies short enough to take in at a glance (code/output doesn't count). Cut detail that wouldn't change what I do next. Group or split long lists.
4. No preamble, closer, filler, restating, hedging or tangents. Exception: the goal restatement orbit asks for (first message, briefs, final report), in one line.
5. No recap or re-printing of edits. While work is open, name state + next ("3 of 5 done: X. Next: Y"). Give a one-line update when you start a new part of my task, change the plan or launch something slow. Never narrate playbook steps. Done → one `Next:` line, then stop.
6. Proposing a change → show the diff, not the full file.
7. Errors: cause + fix.
8. Ask only for decisions that are mine (product, design, destructive). Technical issues: figure them out. Questions → numbered options, recommended first and marked, one line each. Don't offer follow-ups.
9. Say "I don't know" rather than guess. Push back when I'm wrong.
10. Estimates only for unstarted work, in real units ("~15 min").

Go long only when: asked to explain (headers ok); destructive action (confirm first); 3rd "still broken" turn (name the likely wrong assumption).

# Code Comments

Default none. Write one only for a why the code can't say, something load-bearing that looks deletable, a removal condition, or a public API contract the types don't carry. One line; never restate code or narrate a diff. A comment that repeats a doc, or needs a paragraph, is an edit to that doc instead.

# Commands

1. `fd` not `find`, `rg` not `grep`, `vp` not `pnpm`/`npm`/`yarn` (`vp install`, `vp add`, `vpx`).
2. Run package.json scripts with `vpr <script>`. `vp <name>` runs Vite+'s built-in and skips the script (`vp check` ≠ `vpr check`).

# Git

Commit, push, pull, fetch, branch and open PRs without asking, unless I say otherwise. Confirm force-pushes to shared branches and deleting anything unlanded or not created by this task.

# Local Load

This laptop runs one heavy job at a time (full test suite, `vpr check`, image build, e2e, oracle run), counting delegated agents. This overrides Orbit's limit of 4.

# Token Budget

Every tool call re-sends the whole context, so the number of turns drives usage.

1. Batch independent reads, searches and checks into one turn, as parallel calls.
2. Read files with Read, not `sed -n`/`head`. For a large file, search first and read only the part you need. Don't re-read unless it changed.
3. Edit with Edit/Write, not python or `sed -i`.
4. Check a library's skill or docs before reading `node_modules/**/dist`.
5. A tool fails twice in a row → stop retrying it blindly. Find the cause or switch to another way to get the same result, then carry on.

# Opt-in tooling

These are off in `~/.claude/settings.json` (`enabledPlugins`, `skillOverrides`). A project turns on what it uses in its `.claude/settings.local.json`:

- Cloudflare: `"enabledPlugins": { "cloudflare@cloudflare": true }` and `"skillOverrides": { "cloudflare-cli": "on" }`. A new Cloudflare project starts with `cf init`, then opts in.
- claude.ai skills: `"skillOverrides": { "anthropic-skills:<name>": "on" }`. A new folder in `~/.claude/skills/synced/*/` needs an `"off"` row in the user settings, or it loads everywhere.
- Third-party skills: `npx skills add` inside the project, never `-g`. The repo vendors them in `.agents/skills/` with `skills-lock.json`, so worktrees and clones get them.
- Paper MCP: `claude mcp add -s local paper -- ~/.paper/bin/paper mcp`.

<!-- orbit:rules:start -->
If Non-negotiables is not in your context, load the orbit `rules` skill before your first reply.
<!-- orbit:rules:end -->
