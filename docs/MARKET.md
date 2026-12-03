# The Market: a market stall (owner's picks, 2 Dec)

Picked from the option sheet (front page, category page, detail card; red awning A) after the owner's sample
video. A presentation overhaul only: every price, currency, unlock level, requirement and buying rule stays
where it is (HudMarket.card_face / price_of, BuildingSystem.can_buy / price_of, Requirements), and buying stays
the one path it is today (FarmHud.place_requested -> placing; gems through the same).

## Shape
- **Frame:** one of the interface's boxes taking the screen (docs/UI.md "Barnlight"): the page in its dusk
  frame, and across the top the strip of the farm's sky with the page's title (Market, Animals...), the coins and
  gems on paper plates, the search and Close. The stall's awning, wood sign and posts of 2 Dec gave way to it
  (the owner, 3 Dec: "Sky header", asked which of the two the Market should keep). A back chip on category pages.
- **Front page:** eight category tiles in two rows (Seeds, Trees, Animals, Buildings, Decorations, Vehicles,
  Limited, Gems): each its picture large on a soft lit stage, its name, a line ("12 you can buy"), and a red
  badge for things unlocked since the Market was last opened. Shortcuts (the gem meter's +, a goal's Go, the
  "Saving for" strip) open the right category page directly.
- **Category page:** a rail of sub-filters on the left (All, then the category's sections: Chickens, Cows...;
  Animal homes, Storage, Crafting; Fences, Paths, Flowers...), a row of tall cards to swipe (about four on a
  phone), and filters under it (Can buy now, Coins, Gems).
- **Tall card:** name on top, the picture large on a lit stage, the price on a pill at the bottom. States:
  can buy (bright), too dear (price red), locked (picture greyed, lock, "Level 12"), needs something first
  ("Needs a Bloom Garden"), at its limit ("2/2", tick), new (red "!"), limited (a corner ribbon), today's deal.
- **Detail card:** tapping a card opens it over a dim: the picture large, name, what it gives and how often,
  mastery stars, the needs as a ticked list (Requirements), Buy (coins) and Buy now (gems where it has a gem
  price; an ad for missing coins where offered); Buy closes the Market and puts it in hand to place, as today.
  Nothing is bought by a tap on a card.
- Seeds keep the seed list's own rules (pick a seed to plant), shown on the same tall cards; Land and the
  Mystery Box are cards on the Buildings and Decorations pages; Gems shows the packs as cards.
- **Search:** a paper search pill at the top searches the whole Market (one typo forgiven, SearchIndex) and
  shows the matches as tall cards; clearing goes back to the page. Gems without a store on the device says so
  under a large gem.
- **Guide:** the guided start's arrow points at the page's tile on the front page, at the card on its page, and
  at Buy when the detail is open (`MarketStall.card_of`).

## Not changed
Catalogue, prices, unlocks, requirements, limits, deals, the gem store's purchase flow, placing, saves.
