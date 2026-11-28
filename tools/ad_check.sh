#!/bin/sh
# The ads checked end to end on an emulator with Google's test ads (start-check.yml, input ads): a debug build with
# user://ad_check plays a player in the EU, so Google's consent form must come; this agrees to it, then each
# format plays once (the rescue's rewarded ad, the gift's rewarded interstitial) and must give its reward. The
# game writes each step as "ADCHECK ..." (rewarded_ads.gd). docs/ADS.md. Needs adb with one device, the debug APK
# at $1 (its package $2).
APK="${1:-farm-game-debug.apk}"
PKG="${2:-com.example.farmgame.debug}"
adb install -r "$APK"
adb shell "run-as $PKG sh -c 'mkdir -p files; touch files/ad_check; ls files'"   # (one string: run inside run-as)
adb logcat -c
adb logcat -v time > game.log 2>&1 &   # (kept as it comes: the phone's own log is a small ring, soon overwritten)
LOGCAT=$!
adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >/dev/null
seen() { grep -q "ADCHECK $1" game.log; }
wait_for() {   # $1: the words, $2: seconds
  t=0
  while [ $t -lt "$2" ]; do seen "$1" && return 0; sleep 3; t=$((t + 3)); done
  return 1
}
tap_text() {   # taps the first thing on screen whose text matches $1 (Google's form is a web page)
  adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1
  b=$(adb shell cat /sdcard/ui.xml | tr '>' '\n' | grep -iE "text=\"($1)\"" | head -1 \
    | sed -n 's/.*bounds="\[\([0-9]*\),\([0-9]*\)\]\[\([0-9]*\),\([0-9]*\)\]".*/\1 \2 \3 \4/p')
  [ -z "$b" ] && return 1
  set -- $b
  adb shell input tap $(( ($1 + $3) / 2 )) $(( ($2 + $4) / 2 ))
}
result=""
note() { result="$result$1\n"; echo "$1"; }
if wait_for "consent form shown" 120; then
  note "PASS the EU consent form came"
  sleep 4
  tries=0
  until seen "consent given" || [ $tries -ge 5 ]; do tap_text "Consent|Accept|Agree|Accept all|OK"; sleep 4; tries=$((tries + 1)); done
  seen "consent given" && note "PASS agreeing closed it" || note "FAIL the form would not close"
else
  note "FAIL no consent form"
fi
for which in rescue gift; do
  if wait_for "playing $which" 150; then
    note "PASS the $which ad loaded and played"
    if wait_for "reward $which" 90; then note "PASS the $which ad gave its reward"; else note "FAIL no reward from the $which ad"; fi
    sleep 3
    adb shell input keyevent KEYCODE_BACK   # (closes the ad once watched)
    sleep 2
    tap_text "Close|Skip|×|X" || true
    wait_for "closed $which" 30 && note "PASS the $which ad closed" || note "FAIL the $which ad did not close"
  else
    note "FAIL the $which ad never played"
  fi
done
kill $LOGCAT 2>/dev/null
grep "ADCHECK" game.log > ad-check.log
{ printf "$result"; echo "--- the game's ad log ---"; cat ad-check.log
  echo "--- the game's own lines: $(grep -c 'godot' game.log) ---"; grep "godot" game.log | head -40
  echo "--- the moments before it died, if it did ---"
  grep -B60 -m1 "WIN DEATH" game.log | grep -vE "SemanticLocation|Phenotype|ZappDownloader|YouTubeMusic|Backup  :" | tail -45
  echo "--- why it died, if it did ---"
  grep -E "FATAL|AndroidRuntime|Caused by|Fatal signal|F DEBUG|F/DEBUG|SIGSEGV|SIGABRT|#[0-9]+ pc|has died|E/godot|SCRIPT ERROR" game.log | head -80
  echo "--- the game's last lines ---"; grep -E "godot|Ads|UserMessaging|FATAL|AndroidRuntime" game.log | tail -60; } | tee ad-check.txt
grep -q "^FAIL" ad-check.txt && exit 1 || exit 0
