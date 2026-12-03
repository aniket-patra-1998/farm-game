# Play Console forms: the answers (draft, 3 Dec)

What the game actually does, from the code, for the forms the owner fills in. Check each against Google's own
"data disclosure" pages for the SDKs (AdMob, Play Billing, Play Games) when filling them in: those pages are the
authority for what each SDK collects.

## Privacy policy
https://farm-game-packs.pages.dev/privacy/ (data/remote/site/privacy.html, published by .github/workflows/packs.yml
on every push that changes it). Updated 3 Dec for cloud save, the clock check and crash reports.

## App content
- **Ads:** yes, rewarded ads only (AdMob).
- **In-app purchases:** yes (gem packs, starter pack, the Farm Pass).
- **Target audience:** 13 and over (the policy says so; choosing younger ages brings the Families rules, which
  limit ads and SDKs). Ads are rated PG (`max_content_rating` in data/ads.json, for teens).
- **Content rating questionnaire:** no violence, no gambling with real money (Mystery Boxes are bought with gems,
  which can be bought with money: answer the "random items bought with currency" question yes if asked), no user
  chat, no sharing of location, digital purchases yes.
- **Government app, news app, health app:** no.

## Data safety
Data is encrypted in transit (every connection is HTTPS). Players can ask for their data to be deleted: uninstalling
removes it from the phone; analytics data by the email on the Play page (GameAnalytics deletes by user id).

| Data type (Play's names) | Collected by | Shared? | Purpose | Optional? |
|---|---|---|---|---|
| Device or other IDs (advertising ID) | AdMob | yes, with Google for ads | Advertising, fraud prevention | no (the ads SDK runs for every player) |
| Approximate location (from the IP address) | AdMob | yes | Advertising | no |
| App interactions | AdMob, GameAnalytics | AdMob: yes; GameAnalytics: no | Advertising, Analytics | GameAnalytics: yes (Settings → Share play statistics) |
| Crash logs, diagnostics | GameAnalytics (error events) | no | Analytics, App functionality | yes (the same switch) |
| Device or other IDs (GameAnalytics' random id) | GameAnalytics | no | Analytics | yes |
| Purchase history | the game (Play's purchase tokens, kept on the phone) | no | App functionality | — |

Not collected: name, email, contacts, precise location, photos, messages, files.
Cloud save: the farm is kept by Google Play Games in the player's own account; the game never sends it to us. Play's
help says data handled by Google Play services under the player's account need not be declared, but check the
current wording when filling in the form.

## Before submitting
- The AdMob publisher id in data/ads.json (`publisher_id`), so app-ads.txt is served at the developer website.
- The developer website on the Play page: https://farm-game-packs.pages.dev (it serves app-ads.txt and /privacy/).
