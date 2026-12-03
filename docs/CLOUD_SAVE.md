# Cloud save (Google Play Games Saved Games)

Owner, 3 Dec: a lost or new phone keeps the farm. `CloudSave` (`Game.cloud`, scripts/systems/cloud_save.gd) keeps the
farm as one Saved Game named `farm` in the player's Play Games account, through the Play Games Services plugin
(addons/GodotPlayGameServices: godot-sdk-integrations/godot-play-game-services v3.4.0, MIT, vendored with two changes
noted at the top of its export_plugin.gd).

## How it behaves
- Android only, and only in a build whose export preset sets `godot_play_game_services/game_id`; with no id the
  plugin adds nothing to the build and `Game.cloud` is null (today's builds, until the id is set).
- At the start Play Games signs the player in by itself (Settings → About has "Sign in" when it did not). The cloud's
  farm is then read and compared (`CloudSave.decide`):
  - none, or older than this phone's: this phone's goes up;
  - the same save: nothing;
  - newer (played on another phone, or a new phone): a card asks "Use that farm" or "Keep this one". Nothing goes
    up before the answer, so a new phone never overwrites the farm it should bring back. Back on the card leaves it
    for the next start (and nothing goes up meanwhile);
  - saved by a newer app: never loaded; the player is told to update.
- "Use that farm": this phone's save is kept as `save.json.before_cloud`, and the cloud's opens in its place.
- Up again when the app leaves the screen and every 5 minutes while the save changes. What goes up is the save
  file's own text, gzipped and in base64.
- Tests: saving test 705 (packing, the decision). The plugin itself only runs on a phone.

## What the owner sets up (Play Console and Google Cloud)
1. In Play Console, the app is a **game**; open **Play Games Services → Setup and management → Configuration**,
   choose "No, my game doesn't use Google APIs" (or link the existing Cloud project), and create the Play Games
   Services project.
2. Turn on **Saved Games** in its properties.
3. **Credentials**: add an Android credential for package `com.aniketpatra.barnlight`, with the SHA-1 of **both** the
   upload key (the keystore CI signs with) and Play's app signing key (Play Console → Test and release → App
   integrity). Without the right SHA-1 sign-in fails silently.
4. Add your own Google account (and the closed testers') under **Testers** while the Play Games project is in
   testing, then publish it with the app.
5. Send the **Game ID** (the number on the Configuration page): it goes into export_presets.cfg,
   `godot_play_game_services/game_id` of the Android release preset.
6. Then on a phone: install from the Play test track, check that Settings shows "Saved", play a little, install on a
   second phone (or clear the app's data), and confirm the "Your farm in the cloud" card brings the farm back.
