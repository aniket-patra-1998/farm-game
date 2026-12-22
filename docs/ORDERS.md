# Orders

Owner, 5 Dec: delivery requests with their interface, icons and economy; orders made from what the player has
unlocked and has; rewards by level; rarity by level; varieties that give animal babies; a rank that grows like a
bounty. Picks from a sheet: layout B (crates that fill), the crate button, the seal for points, the rosette for
rank; the crate from level 6. The design and its research: the project doc `claude/delivery-orders-design.md`.

## The parts
- **Rules** (`OrderSystem`, `Game.orders`; data/orders.json, every number). The neighbours (data/social.json) ask
  for goods the farm makes now: crops unlocked (a common order only quick ones; never the first lesson's), the
  produce of the animals and trees it keeps, crafted goods it can make (uncommon and rare orders: goods go to
  orders first, owner 5 Dec), and for a legendary order a crafted good or a mastered crop. Amounts are visits of
  what the farm makes (a share of its plots for a crop, its givers for a produce), between `least` and `most`.
- **The crate.** A started order takes its goods where the farm pays for them: FieldSystem.harvest (a requested
  crop goes in, unsold: "for Maple" floats instead of coins) and CollectSystem.collect (each animal or tree whose
  produce is needed gives its share, and those coins are not paid). Goods held (bushels, crafted goods) go in with
  "Put in what I have". Fill the rest for gems (each good at its worth, at least one: Game.gems_for_coins).
- **Rarity** (the game's four, data/feedback.json): common, uncommon from 8, rare from 15, legendary from 25;
  chances by level in a line between table rows, raised by delivery rank; at most two rare and one legendary a
  week (rolls `order_rare`, `order_legendary`). Common and uncommon pay coins (their goods' worth, x1.25 to level
  15, x1 to 30, x0.8 after: the late game's idle coins) and XP, uncommon a building part; rare a young of a kind
  the farm keeps; legendary a prize (a breed it does not own, a bred young with a pattern, Love Potions). Every
  order pays XP and delivery points (1, 2, 4, 8). Gifts pass RewardRules (source `orders`).
- **Rank**: points to 20 ranks; slots 2 to 5 (ranks 1, 3, 6, 10); a Love Potion every fifth rank. A sent order's
  slot waits (5 to 20 minutes by level), a thrown one longer (6 to 30); an ad brings the next now (3 a day).
- **Interface** (`HudOrders`, the Orders button on the side menu with its count of full crates): the rank,
  with one button for the whole board beside it (owner's pick A, 22 Dec: "Send all" when two or more crates are full,
  else "Start all" when two or more wait; `send_all`, `start_all`), then a
  card a slot: the crate and its bar, who asks with the rarity's pill and edge, each good have/need, what it pays,
  Start / Filling (tap to stop) and Fill for gems / Send, Throw away; a waiting slot's time and Now (ad).

## Not done yet (docs/OPEN_ITEMS.md "Orders")
The Wagon (a big timed order with medals), neighbour hearts, the board standing on the farm, a crate mark over a
field whose harvest goes to an order, a coloured coat as a legendary ask, the balance sim's orders player.
