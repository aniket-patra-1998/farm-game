# Breeding

Owner, 5 Dec: breeding is one farm-wide system and each animal family's breeding is a line of it ("a cheap way to
add variety"); FarmVille's sheep breeding first; stingy; the stall interface (pick A); performance looked at before
building. The design and its reasons: the project doc `claude/sheep-breeding-design.md`.

## The parts
- **Rules** (`BreedingSystem`, `Game.breeding`; data/breeding.json). A line is data: its home, mother, father and
  young kinds, the patterns and colours it wears, what its plain animals wear, the fathers it sells, its words.
  Lines now: sheep (Sheep Pen), pig (Pig Pen), chicken (Chicken Coop; the white rooster and yellow chick, owner's
  pick 5 Dec, made for it), horse (Horse Stable; mane colour its second trait).
- **Coats** (`CoatLook`; data/coats.json, the library: every pattern and colour once). Drawn per pixel by the master
  material's own shader (shaders/coat_pattern.gdshaderinc) on each family's own file: a coat is a material's values,
  one material shared by every animal of a file wearing that coat. The files carry where each point is on the coat
  (tools/animal_art `export._coat_points`, `registry.COATED`); data/animal_coats.json, written by the export, says
  the colours each file was painted in and its coat's size.
- **Ids** (`BreedId`): `sheep@dots@mint@plum` is a sheep wearing that coat; a young one says what it grows into
  (`lamb>ram@dots@mint@plum`). `Catalog.add_bred` makes one known as its kind's animal with its coat (never in the
  Market; its sale value by its pattern's tier). Every bred id in a save is made known before the save is checked
  (`know_all`, called by Persistence), so homes, the Barn, the inbox and the farm keep them.
- **Interface** (`HudBreeding`; 9 Dec: its own page, `hud.breeding.open(uid)`, from the Breed tab of a home's sheet:
  pairs as chips, the pair and its likely young on one screen, Change to choose a parent, the book a chip away).
  Before 9 Dec: the Breed tab of a home with a line (BuildingSheet). Stalls at work first (the
  pair, the time left, Sooner with an ad, Now with gems; the young named when it comes, new in the book or not,
  Welcome takes it in), then one empty stall: two slots that say what each parent gives, the home's ready parents
  in a drawer (a CardList), the likely young in words with a meter of dots (the exact odds on a tap), the potion as
  one choice, Breed. Under them: Love Potions (an ad a day, a few for gems), the book and breeder level, the
  fathers for sale.

## The rules (stingy)
- Every pairing gives a young, after a day (each Love Potion, at most two, halves it and adds 5 points).
- The young wears its mother's coat. Its father's pattern and mark pass only by chance, by tier: common 20%,
  uncommon 10%, rare 5%, seasonal and weather 3% (twice as likely in its season or weather); otherwise plain. One
  young in 33 is a colour neither parent has. Mother or father to be, half and half.
- Luck (owner, 30 Dec: a middle ground, "careful not to be too generous", as players breed for years): from the third
  young in a row with nothing new, each adds 2 points to the chance of a common or uncommon coat not in the book yet (or,
  where the pair has none to give, to the colour surprise), 10 at most; less the fuller the book, none from 30 coats.
  Played by the numbers for a year: 83 coats, not 75; dry spells of the first two months ten days, not fifteen.
- Colours mix (owner, 30 Dec; data/coats.json `mixes`, data/breeding.json `mix`): where the mother's and the father's
  colours make a third of the line's, 6 young in 100 wear that. Until the colour is found the page says only "A new
  colour?"; from then on the book shows the mix. Played for a year: 92 coats, not 82; first dry spells the same.
- The page opens with the ready pair likeliest to give something new (`suggest`); in the lists "New!" marks who would.
- A mother rests three days after a young, a father one. A home has a stall at size 1, one more every two sizes, at
  most three.
- The young lives in the home (it takes a space) and grows up after its first collection; with no room it goes to
  the Barn (RewardRules source `breeding`).
- Breeder levels (XP from each young by its tier) sell fathers in new patterns for coins; a potion every fifth
  level; book milestones (10, 40, 80 coats) give potions. Seasonal fathers are sold for gems in their season,
  weather fathers any time.
- A phone notice when a young comes (PhoneNotices).

## Performance
- No new model and no new shader per coat; one material per coat worn (shared by every animal wearing it, dropped
  when none does); no extra draw.
- No value per animal (instance uniforms): a standing rule (finds_test 375). The first try put them on the master
  material, and every building and tree then took one of the renderer's few thousand places (4096 on the GL
  renderer): the showcase farm ran out.
- A coat costs a few shader steps on the pixels it covers; anything without a coat pays one comparison.
- Stalls keep a start and an end like building timers; nothing runs every frame.

## Not done yet
In docs/OPEN_ITEMS.md ("Breeding"): the hens' egg colour as their second trait, the other potion sources (the login's seventh day, a
neighbour's weekly gift, the Farm Pass), the book's 80th milestone's father of the player's choosing, the Flock Book
page, the reveal moment for a new coat, the balance sim's breeding player.
