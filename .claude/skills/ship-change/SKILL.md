---
name: ship-change
description: "Barnlight: put a finished change on a branch and open its pull request (bring main in, commit, the pre-push check, push, the pull request's text, the handoff note). Use when work on this repo is ready to commit, push or hand over."
---

# Shipping a change

1. **Branch.** One feature, one branch from `origin/main` (`tools/dev.sh sync` first). Merging into main is
   the owner's call unless this session was told it is the one that merges.
2. **Scope.** `git status --short` and `git diff --stat` before committing: only files the task needed. Add
   files by name, never `git add -A` (scratch files and untracked folders get swept in). An unrelated problem
   found on the way is reported, or noted in docs/OPEN_ITEMS.md, not fixed in the same change.
3. **Bring main in** before the last check (`tools/dev.sh sync` says how far it moved): rebase a branch nobody
   else has, merge one that is already pushed. A conflict in a generated file (docs/CATALOG.md,
   art/manifest.json, data/art_versions.json, the level packs): take either side, then `tools/dev.sh regen`.
4. **Check** with the check-change skill: `tools/dev.sh full`, `tools/dev.sh status 540`.
5. **Commit.** The first line says what changed and why in plain words; a few bullets below for the parts; then
   the attribution lines this session was given. The owner's words that asked for it belong in the message.
6. **Push** with a plain `git push origin <branch>`: the hook lets a stamped tree through. If it starts the
   full check instead, the tree changed since the stamp: stop it and run step 4 again.
7. **Pull request.**
   `gh api -X POST repos/aniket-patra-1998/farm-game/pulls -f title="..." -f head=<branch> -f base=main -F body=@<file>`
   The body: "What this does" (bullets a reader who was not here can follow), then "Checks" (what ran and
   passed, any target missed and whether it repeated, and what was not checked: a phone, a panel in the running
   game). Update a pull request's text when later commits change what it does.
8. **Hand over.** A new section at the top of docs/NEXT.md, ten lines at most: what exists now, where, the test
   numbers, what is not done. Parked ideas go to docs/OPEN_ITEMS.md. CI reviews every push (REVIEW.md); its
   findings are fixed in the next change.
