# build-runner-cache-tool

Local-only cache for `.dart_tool/build` (build_runner output), keyed by git branch name.
Avoid re-running `dart run build_runner build` on every branch switch.

## Painpoint

Switching branches wipes/staleifies `.dart_tool/build`, forcing a full
`build_runner build` rerun each time. Slow on large codegen projects.

## Design decisions

- **Local-only scope**: cache lives in `.brc-cache/`, gitignored, never shared
  across machines. No path normalization needed — absolute paths baked into
  generated code always match the local machine.
- **Branch name as cache key**: no hashing in MVP. Simple, good enough since
  cache is per-machine anyway.
- **No compression**: plain directory copy (`cp -r`), not tar, for MVP speed.

## Structure

```
.dart_tool/build/          # what build_runner actually reads/writes
.brc-cache/
  master/
  feature-deep-link/
  feature-fcm/
```

## Files

- `brc.sh` — the tool. `save`, `restore`, `clean` subcommands.
- `.git/hooks/post-checkout` — auto save/restore on branch switch.
  **Not version-controlled by git** (hooks live outside the repo's tracked
  tree). Anyone cloning this repo must install it manually — see below.

## Install (per clone)

```bash
chmod +x brc.sh
cp hooks/post-checkout .git/hooks/post-checkout   # once hooks/ is committed, see TODO
chmod +x .git/hooks/post-checkout
```

> TODO: hook currently lives only in `.git/hooks/`, not committed. Move a
> copy into a tracked `hooks/` dir and add the install step to a setup
> script so new clones get it automatically.

## Usage

```bash
./brc.sh save      # snapshot current branch's .dart_tool/build into cache
./brc.sh restore   # restore cache for current branch, or build_runner + save if missing
./brc.sh clean      # delete cache entries for branches that no longer exist
```

Hook fires automatically on `git checkout <branch>`:
1. resolves the branch name for `$PREV` (the commit HEAD pointed to before checkout)
2. saves `.dart_tool/build` under that previous branch's cache key
3. restores (or builds) cache for the branch just checked into

## Known bug fixed

Naive `post-checkout` save (using `git branch --show-current` post-switch)
saves the *old* build output under the *new* branch's name, corrupting the
cache. Fixed by resolving `$PREV` via `git name-rev` to get the real
previous-branch name before saving.

## Tested

Manual branch-switch test (`master` → `feature-x` → `master`) confirms
correct content restored per branch, no cross-contamination.

## Follow-ups (if adopted)

- `brc.sh clean` — done in MVP, wire into a periodic call or hook.
- Guard against `pubspec.lock` drift: hash the lockfile, skip/warn restore
  if cache was saved under a different lockfile hash.
- Commit `hooks/post-checkout` into the repo + an install script
  (`./install.sh` copying into `.git/hooks/`), since git never
  auto-installs hooks from tracked files.
- Consider tar/compression if `.dart_tool/build` gets large.
