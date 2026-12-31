# The Market: a market stall (owner's picks, 2 Dec)

Picked from the option sheet (front page, category page, detail card; red awning A) after the owner's sample
video. A presentation overhaul only: every price, currency, unlock level, requirement and buying rule stays
where it is (HudMarket.card_face / price_of, BuildingSystem.can_buy / price_of, Requirements), and buying stays
the one path it is today (FarmHud.place_requested -> placing; gems through the same).

## Shape (as built 31 Dec, the owner's pick; the front page of tiles and the swiped row of 2 Dec gave way to it)
- **Frame:** one of the interface's boxes taking the screen (docs/UI.md "Barnlight"): across the top the strip of the farm's
  sky with the name, the coins and gems on paper plates, the search and Close.
- **Pages:** a rail down the left, always there: Seeds, Trees, Animals, Buildings, Decor, Vehicles, Limited, Gems, each its
  picture and name, a red count when this very level opened something in it. It opens where it was left.
- **A page:** its sections as chips (dragged sideways) and the "Can buy now" switch over a grid of cards that scrolls down
  (`LateCards` with `across`: a card is made as it comes into view), as many across as fit, the start of a third line showing.
  "Saving for" stands under the cards of the page that sells it.
- **Card:** the picture on a warm band, the name (on two lines before it is cut), a line (a crop's time and earnings), the
  price: gold when it can be paid (a tap on it buys: the thing is in hand to place; one priced in gems opens its detail,
  which asks first), red on paper when too dear, a lock and its level when locked. The rest of the card opens the detail.
- **Detail card:** tapping a card opens it over a dim: the picture large, name, what it gives and how often,
  mastery stars, the needs as a ticked list (Requirements), Buy (coins) and Buy now (gems where it has a gem
  price; an ad for missing coins where offered); Buy closes the Market and puts it in hand to place, as today.
- Seeds keep the seed list's own rules (pick a seed to plant), shown on the same tall cards; Land and the
  Mystery Box are cards on the Buildings and Decorations pages; Gems shows the packs as cards.
- **Search:** a paper search pill at the top searches the whole Market (one typo forgiven, SearchIndex) and
  shows the matches as tall cards; clearing goes back to the page. Gems without a store on the device says so
  under a large gem.
- **Guide:** the guided start's arrow points at the page's tab, at the card on its page, and
  at Buy when the detail is open (`MarketStall.card_of`).

## Not changed
Catalogue, prices, unlocks, requirements, limits, deals, the gem store's purchase flow, placing, saves.
