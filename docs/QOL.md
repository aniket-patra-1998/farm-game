# Quality of life: asking before gems, stopping a craft

Two things every farming game of our kind has, made a step better (owner, 9 Dec: "at least the standard of
competitors and better"). Our own touch on top of FarmVille, which had neither.

## 1. Asking before gems are spent (`GemAsk`)

**The rule.** Every control that spends gems takes two taps: the first arms it, the second (within
`gems.ask_seconds`) spends. It is the game's own "tap again" (selling, clearing a plot, starting over) and the
confirm step Supercell's games put on gem buttons; no box opens over the box you are in.

**Armed, it shows:**
- the button's words become "Confirm", the price and its gem stay, and it pulses once (not with Reduce motion);
- the gem meter at the top shows what you would have left, "120 → 90" (our touch: Hay Day's confirm shows only
  the price);
- the moment `gem_ask` (a soft tick and a short buzz, data/feedback.json).

It disarms when its time is up, when another gem control is armed, or when its box closes. Nothing is spent
until the second tap.

**Which spends ask.** Every spend of at least `gems.ask_from` gems (1: all of them). Settings, Farm: "Ask before
spending gems", on from the start. Turned off, spends under `gems.ask_always_from` go in one tap; bigger ones
still ask, so a slip can never cost a pack's worth.

**Where.** Every gem price button (`UiKit.priced`, through `GemAsk.on_press`: finishing a build or a breed, filling
an order, buying missing ingredients, a full fuel tank, the Queen Bee, flower food, a full bloom, a Mystery Box,
expanding, the farm pass, VIP, potions, a star upgrade); the Market's Buy on a gem-priced building; a goal's
swap for gems; a father offered for gems (his card's badge says "Confirm"); Unwither when none are left (the
Barn's boosts and the helpers' petal: it asks only when it will cost gems).
A test presses each kind once (nothing spent) and twice (spent), and checks that no price button in the
panels is left without the ask.

**Not changed.** A gem button you can't afford stays greyed out, as before.

## 2. Stopping a craft (`CraftingSystem.stop_craft`)

**The rule.** Tap a craft under way in a crafting building's slot row: the strip under it shows that craft, its
time left and "Stop: ingredients back". Stopping frees the slot at once and gives back every ingredient in full,
even past the bushel cap (they were yours). Any craft not yet finished can be stopped, the ones the repeat
(`crafting.repeat`) started included, which is where a wrong start mostly comes from.

**Against the competition.** Hay Day lets you take back only products still waiting in the queue, for diamonds
or an ad. Here it is free and works on a craft already running; what you lose is the time it had run.

**Guarded by time.** A craft started less than `crafting.stop_free_seconds` ago (a mis-tap) stops on one tap;
an older one asks "Tap again" first, as gems do, because its time is lost.

**Counting stays honest.** A stop leaves a restart credit for its recipe (`restarts`, saved). The next start
of that recipe uses the credit and is not counted again, so starting and stopping can't fill a "start a craft"
goal or the crafts-started ribbon. Ingredients bought with gems come back as ingredients, not gems.

**Says.** "Stopped: 3 Wheat, 2 Eggs back" (moment `craft_stop`).

## 3. "Are you sure?" before something worth keeping is sold (`SellCheck`)

**Before.** Every sale was two taps on the same thing (the sell tool, its bubble, its building sheet), whatever it
was: a 50-coin path and a gem-bought, upgraded home full of animals alike.

**Now.** `BuildingSystem.sell_asks` picks what is worth a box: bought with gems, limited, a prize the Market
doesn't sell, built from materials (or a frame with some in), upgraded, holding animals or things, crafting, or a
coin price of `market.sell_ask_coins` and up. Those ask in a small card in the middle, as other farm games do:
"Are you sure?", the thing's picture, "Sell the Coop for 300 coins?", **Keep it** (gold, the one way out; Back
too) and **Sell**, which answers only after `SellCheck.ARM_TIME`, so the tap that opened it can't run on into it.
Everything else still sells on the quick second tap.

**Not asked.** Land (plots) clears as before. Crafted goods sell at their full worth, so they keep their one tap.

## 4. Pictures on their way (breeding page)

A bred animal's card shows its kind's plain picture until its coat is photographed, which needs its kind's model
(ItemIcons). When that model's pack is not on the phone yet, the fathers' list says so under its cards: "Getting
their pictures… 60%" with the Market's thin bar, read once a second from the pack's part file
(`AssetPacks.share_of`). Opening the page asks for the pack if nothing has, in the background, never a tap; the
line goes when it has come and the cards turn into their coats by themselves.
