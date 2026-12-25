---
name: new-content
description: "Barnlight: make a new animal, animal home or decoration from idea to pull request, the same way every time (trial look, movement, build, rules, checks). Use when the owner asks for new animals, a new habitat or a new thing on the farm, or picks one from a trial."
---

# New content

docs/PIPELINE.md is the whole way, step by step; read it once, then work from the step you are at.

1. **Say which step this is.** A look not yet picked: step 2, on a local branch, nothing pushed. Picked: step 4.
2. **Look**: build from the nearest thing there is, `tools/dev.sh show --animals=cow,<new>` or `--home=<id>`, look at the
   picture yourself and fix what is wrong, then send one picture. Never send the art tool's own preview.
3. **Build**: rows, then `tools/dev.sh animals "<name>"`, then `tools/dev.sh ready <id>` until it says ready.
4. **Check** with the check-change skill and fill in the table in docs/PIPELINE.md "Check", with what was not done.
5. **Ship** with the ship-change skill. Merging is the owner's word.

The rules' numbers are in tools/content_rules.json. If a new thing cannot meet one, ask the owner; do not bend it for
one item.
