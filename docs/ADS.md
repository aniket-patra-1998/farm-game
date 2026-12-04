# Rewarded ads

Owner, 27 Nov: ads should feel like a choice, not a chore, and the helpers stay scarce so an ad is worth it.

- **Only rewarded, only chosen.** No banners, no interstitials, no forced ads. Each offer is a button beside the
  thing it helps (the Barn's boosts today) and says first what it gives ("Watch an ad: +1 Farmhand"). Skipping
  costs nothing: everything an ad gives is also found by playing (Google's rewarded-ad policy).
- **What and how often** (owner, 27 Nov: rare items stay rare). Rewards are labelled in data/ads.json:
  *common* (coins and XP scaled by level, a Fertilizer bag, 2 materials, 25 fuel) and *rare* (Farmhand,
  Arborist, Gardener, Unwither, Fertilize All, a full fuel tank, a Mystery Box). Never gems.
  - The gift ladder (the ad-chest pattern): ads 1 to 3 give a common, the 4th a guaranteed rare; the button
    says which ("free gift (2 of 4)", "a rare gift!"). The step carries over between days.
  - A rescue: crops withered, and an ad revives exactly those plots, from the Barn or the Unwither petal when
    no Unwither is left (before gems). It counts as a rare.
  - Balance `ads`: `rares_per_day` 2 (ladder and rescues together; past it the ladder's top gives a common),
    `per_day` 10 (owner, 4 Dec; was 15), `ladder` 4, `min_level` 1 (owner, 28 Nov: no level gate). Remote-tunable.
- **Code.** `AdOffers` (`Game.offers`): caps, the day's count (saved), the reward. `rewarded_ads.gd` (loaded by path on Android only): the ad,
  Android only, through Poing Studios' AdMob plugin v5.1.0 (addons/admob, MIT, core "ads" library only, no
  mediation). It asks Google's consent form (UMP) where the law wants it, then keeps one ad loaded; an offer
  shows only when an ad can play at once. The reward comes only from Google's "earned" callback.
- **Analytics.** `ad:gift:shown`, `ad:gift:taken`, `ad:gift_rare:taken`, `ad:rescue:shown`, `ad:rescue:taken`.
- **Ids.** Google's test app id (the plugin's default, project setting admob/general/android/app_id) and
  test rewarded unit until the AdMob account exists; then put the real ones in project settings and
  data/ads.json, and set up the consent message in AdMob (Privacy & messaging).
- **Safe testing (28 Nov).** A debug build always loads Google's test units (`rewarded_ads.gd` TEST_UNITS), so the
  test app can never play a real ad; the player build plays data/ads.json's. Add your own phone under AdMob →
  Settings → Test devices before opening the player build: playing your own real ads gets accounts suspended.
- **Privacy choices (28 Nov).** Where Google's consent form is required (the EU, the UK), Settings → About shows
  "Privacy choices", which opens Google's form again (its rule). A loaded ad is dropped and loaded again after
  55 minutes (they expire in an hour), so an offer never shows an ad that won't play.
- **The ad check.** Actions → Start check, `check: ads`, with a phone build's run id: the debug build on an emulator
  plays a player in the EU (`user://ad_check`), agrees to Google's consent form, then plays the rescue's ad and the
  gift's ad and waits for each reward (tools/ad_check.sh; the game logs each step as "ADCHECK ...").
- **app-ads.txt.** Put the AdMob publisher id in data/ads.json `publisher_id`: CI then serves app-ads.txt at
  https://farm-game-packs.pages.dev/app-ads.txt; name that site as the developer website on the Play page.
- **Two formats (27 Nov).** A rescue plays the rewarded ad (`android_unit`); the gift ladder plays the shorter
  rewarded interstitial (`android_unit_short`; leave it "" to play the rewarded ad there too). Both are kept
  loaded; if the one asked for is not, the other plays. The gift is still chosen on a button that says what it
  gives, which is the opt-in Google asks of that format. Not yet tried on a phone.
- **Next.** Rescues for weather damage once weather withers crops.

## Where they are offered (owner's picks 1, 2 and 3, 28 Nov)
The Barn's Boosts tab hid them. Now (HudAds, HudMarket.show_about):
1. **Free gift**: a button at the top of the side menu while an ad is ready, its badge the ladder (2/4, or ★ when
   the next is the rare).
2. **Revive**: a button over the toolbar while crops are withered ("Watch an ad: revive 6 withered crops").
3. **Coins**: tapping something in the Market you are short of coins for offers "Watch an ad for N coins": what is
   missing rounded up to `ads.coins_round`, never more than `ads.coins_most_base` + `ads.coins_most_per_level` a
   level (past that, no offer). Counts toward the day's `per_day`; not counted as earned.
No level gate (`min_level` 1). Ads load only after AdMob says it is ready (a load before crashed Android 16).

## More placements (owner, 3 Dec: "do all that is possible")
Each has its own day's cap (`ads.<kind>_per_day`) inside `ads.per_day`, and is offered only while an ad is ready:
4. **Speed-up** (`speed`): a button in the bubble of a growing crop or a crafting building ("Watch an ad: 30 minutes
   sooner", `ads.speed_minutes`). On a crop, every growing crop on the farm ripens that much sooner; on a building,
   its running crafts. Never past ripe or done; offered only with `ads.speed_least_left` (10 minutes) or more left.
5. **Doubling** (`double`): on the daily login board (a second button under Claim) and on a finished story step's
   or project's card (owner, 4 Dec: not on the day's or the week's jobs, nor a collection trade-in: fewer ads). The reward's coins and XP come again, never its items, gems or materials, so
   rare things stay rare. The quest card waits for a tap only when the doubling is offered.
6. **Full tank** (`fuel`): out of fuel, a card offers a full tank (at most once in ten minutes; else the line).
7. **The Farm Pass skips the ad** (`AdOffers.skips_ads`): with the premium track, every offer gives its reward at
   once (analytics `ad:skip:<kind>`), under the same caps.
8. **Quest swap** (`swap`, 4 Dec): after the day's free swap, an ad (or gems) swaps a daily job; `ads.swap_per_day`.
9. **Build time** (`build`, 4 Dec, docs/BUILD_TIMES.md): an ad takes a quarter of a build's or upgrade's time off, 3 a
   build; `ads.build_per_day`.
Every ad button wears the clapperboard (`UiKit.ad_mark`, owner's pick A, 4 Dec).
Left out on purpose: a second Mystery Box spin (the gift ladder already pays boxes); interstitials, banners and
app-open ads (docs/OPEN_ITEMS.md, before launch).
