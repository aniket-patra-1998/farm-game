# Interface plan (landscape)

A whole-new initiative: the HUD and every panel move to one FarmVille-style look, built from one kit, in code.
Principle as everywhere: first pure FarmVille, then our own touch, clearly marked.

## The look: "Barnlight" (lantern-lit), 3 Dec 2026
One look for everything the player reads or presses (the owner's picks of 3 Dec, from sample sheets beside
FarmVille's: look A with the rosette and stamp of look C, wide pop-ups, Poppins Bold kept, the sky border in three
tiers, the Market under the sky, coin and gem 3). It grew from the paper look of November. A test holds it.
- **Surface:** a warm page (`paper`) with round corners in a dusk-blue frame (`frame`), a gold line inside the
  frame (`FrameLine`) and a soft blue shadow. Every box takes it through `UiKit.paper(box, margin)`; a box keeps
  the size it had (the frame is counted in its margin, never under `frame_room`). On a box that takes the screen
  a glint travels round the line; on one that stays up over the farm the line is still; at night it burns warmer.
  Inside: flat sections with a thin `divider` line, never a box in a box (`UiKit.paper_theme`).
- **Sky, in three tiers** (the owner's idea): a panel's header is a strip of the farm's own sky at this hour and
  in this weather (`SkyBand`, `shaders/sky_band.gdshader`: clouds, the sun or moon where the hour puts it, stars,
  rain, snow); a pop-up has it down its picture column; a small box (a confirm, a toast, a sheet) has only the
  line. Nothing moves behind words: titles and counters stand on paper plates (`UiKit.title_plate`). No script
  runs each frame for it (it asks the clock and weather every `LOOK_EVERY` seconds); on the low quality level it
  is the plain sky. Not yet measured on a phone. Every panel and card has it (`SkyBand.under(box, header)`: the
  daily login, the hub, the goals, the away card, a building's sheet, the moment card, the offline gate; owner,
  3 Dec); titles stand on plates over it. Clouds are whole puffs, rounded off inside the strip, never cut by its
  edge. The Farm Pass is three cards over a track (`PassPage`, `PassTrack`: plain paper, navy and gold) and the Rewards page a VIP page (`VipPage`), as the farm games
  lay them out.
- **Pop-ups are wide**, for a phone held sideways: the picture at the left, the words and the button at the right
  (`LevelUpPopup`: the level on a prize `Rosette`).
- **Words by role** (`BookPanel.INK/SOFT/HEAD/GOOD`, `UiTheme` "ink", "soft", "note", "price_short"): ink for what is
  read, soft for what is said beside it, note for a reason something can't be done, red for short of something.
  Every word on the paper reaches 3:1 contrast (`menus_test`); no cream or yellow words from the old wood.
- **Title:** bold ink on its plate, at the left; the same round cross at the right on every panel and sheet
  (`UiKit.close_button`). Titles, buttons and big numbers use the true bold (`UiTheme.heavy`); counters that tick
  keep the one-width digits (`UiTheme.bold`).
- **Buttons, three kinds:** the one main action in lantern gold with ink words and a soft warm shadow, no hard
  line under it (`UiKit.primary`; at most one per panel or sheet); ordinary cream buttons (`FarmHud._panel_button`); quiet text buttons for Move, Turn, Sell
  (`UiKit.quiet_button`). Every button, pill and switch is at least panel_button_height each way to tap (`UiKit.tappable`; the menu sweep checks it).
- **Tabs:** pills on paper, the chosen one in the frame's dusk blue (`UiKit.tab_button`).
- **Money:** the coin (the app icon's barn struck on it) and the gem (a round-cut stone seen from above) are
  drawn as the item pictures are, with a lit and a shaded side (`tools/make_ui_icons.py`). Counters are paper
  pills with a gold edge and a gold "+". Three mastery stars become a "Mastered" stamp (`MasteryStars`).
- **Items:** white cards with a light edge (`CardFace`, "card_face"), contents as picture tiles with counts
  (`UiKit.count_row`), progress as a light track with the accent fill (paper theme's ProgressBar).
- **Text:** never a letter a line (`PanelText`), sizes through `UiTheme.font`, never under the smallest.
  Where body text would fall under the floor (a phone: 14 dp), the whole type scale is lifted together
  (`UiTheme.font_for`), so caption, body, heading, title and display keep their steps (2 Dec). Panel titles
  are the title role; button words body (`UiKit.paper_theme`); a card's name shrinks to fit, at least 12 dp,
  then ends in "…" (`CardFace.fitted_px`). `UiTheme.pretend(scale, least)` draws the interface as a phone.
- **Motion:** every surface opens and closes in one motion (`UiFx.open` / `close`, `open_with` for its own look):
  it fades in, grows from 0.94 and rises 8 px into place in 0.22 s, eased out; it closes the same way back in
  0.16 s, eased in, and is hidden only then (`is_open` is whether it is up; a closing one takes no taps). Either
  way it turns back from where it is; a tab's page fades in (`UiFx.crossfade`, 0.12 s). A bottom sheet slides
  instead of growing; words over the farm and full-screen cards only fade. A test holds every surface to it.

## Decisions (agreed)
- Neighbour bar: no neighbours yet, so the bottom strip stays a placeholder (a quick bar of tools, our own touch).
- Currency: coins and gems. Gems get FarmVille's Farm Cash treatment (a bar with a "+").
- Font (owner's pick D, 4 Dec): Barn Sans (Baloo 2, tools/make_fonts.py) for words, the project setting `theme/custom_font`; Titan One for titles, buttons and (digits one width, Barn Numbers) numbers.
- Icons: drawn in code (coin, gem, star, eye, speaker, note, magnifier, camera, arrow, ribbon), sharp at any size.
- Orientation: landscape only for now. Portrait is an open item (see docs/OPEN_ITEMS.md).

## Components: FarmVille against ours
| Component | FarmVille (references) | Ours today | Plan |
|---|---|---|---|
| Coin bar | Gold coin stack icon, number in a green glossy bar, "+ Add Coins & Cash" under it | Yellow text label | Icon + glossy bar, tap opens the Market |
| Cash bar | Green note icon, number in a teal bar | Light-blue text label | Gem icon + teal bar with "+" |
| XP and level | Wide dark bar with white fill, gold star holding the level at its right end | Text "Level N", plain progress bar, numbers | Bar + star badge with the level; numbers on tap |
| Farm name | Brown plaque with a speech-bubble button | None | Plaque with the farm's name (editable in Settings) |
| View toggles | Left column: eye (hide UI), speaker (sound), note (music) | None: sound in Settings, the interface rests on an idle farm, pinch zooms | Removed (fewer things to tap) |
| Menu | Market and others as bottom buttons | Four text buttons on the top bar | Icon buttons: Market, Collections, Ribbons, Settings |
| Tool panel | Bottom right wooden panel: select arrow, ribbon | Long scrolling row of text buttons | Icon tool panel (select, plow, fertilize, store, move, rotate, sell); helpers and fuel in a second row |
| Zoom | Bottom right: zoom in, zoom out, fit, camera | Pinch and wheel only | Four icon buttons wired to FarmCamera |
| Bottom strip | Neighbour portraits with level and score | None | Placeholder: quick bar of the seeds in use |
| Panels | Wooden frame, tabs, item cards with price badges | Plain cream panels | Same kit: tabs, cards, price badges |
| Toasts and floaters | Floating +coins and +XP from the item | Exists (Feedback colours) | Keep; align to the new bars' positions |

## Heads-up display as built (31 Dec 2026, the owner's pick)
- Every button over the farm is one kind of tile (`UiKit.tile`): a warm rounded square, its picture, its name under it where
  it opens a page; a red count when something waits.
- Top left: the farmer's picture with the XP as a green ring and the level's star (`PlayerBadge`; a tap opens the hub, held
  it says the XP), the coin and gem pills (a tap opens where more come from). Middle: the farm's name with the sky's sign
  (a tap says the season, the sky and the forecast) (`HudTop`).
- Left: the doors, the daily gift, the quests, the Pass and a free gift (`HudDoors`). Right: Market, Barn, Inbox and More
  (`HudSide`, `HudMore`: collections, ribbons, Settings).
- Bottom left: the boosts (`HudHelpers`: a flower of tiles) and the order board once it is open. Bottom right: Select, Plow,
  Fertilize, Harvest and, largest in the corner, Seeds (`HudTools`); above them Repair all, Next ready and the whole farm.
- A building's panel (`BuildingSheet`) is wide: on the left its photo from edge to edge (`PhotoSlider`: swiped or stepped
  through every size it can grow to, its name and stars following; the Barn is shown as it is), over it its name, its size in
  stars, the time to wait in words or the one big button, green; on the right its tabs, Move, Turn and Sell, a bar with its
  words beside it, who lives there with a free place to fill, and the next size's photo with Upgrade. No sky strip on it.
- A thing for sale is its photo over its name and price, the photo filling the card's top (`PhotoView`).
- A new farm sees only what its goals need (`HudReveal`, data/reveal.json). On a short screen a column folds inward.

## Phases
1. Spec: this document. Done.
2. Kit (`scripts/ui/ui_kit.gd`, `data/ui_theme.json`): wood panel, glossy bar, star badge, bevelled button, plaque,
   icon drawing (`UiIcons`), all from data (colours, sizes, radii). A test checks every colour/size name exists.
3. Heads-up display (done): top bars, left toggles, tool panel, zoom buttons, bottom strip; `hud.gd` keeps logic,
   layout moves to `scripts/hud/hud_top.gd` and `hud_tools.gd`. All text through `tr("KEY")`; sounds and buzzes via
   `Feedback.moment`. `coins_target()` / `xp_target()` follow the new bars.
4. Panels: Market, Barn, Collections, Ribbons, Settings, crafting and building panels on the kit.
5. Polish and checks: touch targets at least 48 dp, a layout test at 16:9, 18:9 and 4:3, no overlaps and nothing cut off,
   CI screenshots of the HUD, performance probe (the HUD must add no per-frame cost when idle).

## Rules for this work
- No hard-coded colours or sizes in layout code: everything from `ui_theme.json`.
- The tutorial banner, placing bar and toasts keep working at every step; a test per phase.
- Existing tests (and tap targets used by tests) keep passing; new behaviour gets its own test.
- Words a player reads (owner, 13 Dec: "clean and compact and logical without a lot of cognitive overload"):
  one fact a line; the number first; nothing a tab or button already says; about eight words at most. Plain
  words, never ours ("round", "accepted", "x2", "(s)": `tools/strings_lint.py` fails on them); one and many
  as two lines. A button that can't be pressed says why under it (a phone shows no tooltip).
