extends Node
## The rewarded ad itself (docs/ADS.md), through Poing Studios' AdMob plugin (addons/admob, MIT): on Android
## only. It asks Google's consent form first where the law wants one (UMP: the EU, the UK), then starts the
## SDK and keeps one ad of each format loaded (the rewarded ad, and the shorter rewarded interstitial for the
## gift ladder), so an offer shows only when it can play at once. Elsewhere (the desktop, tests)
## nothing is made and no offer shows. The unit and the content rating are data/ads.json. Loaded by path, on
## Android only (AdOffers.begin_ads): its plugin classes make stand-in nodes wherever they are first loaded.

const RETRY_SECONDS := 60.0
## How long the consent step may take before ads go on without its answer (Google's form once never answered
## on the emulator, neither the form nor an error, and ads never started at all: 6 Dec).
const CONSENT_SECONDS := 20.0
const CHECK_FLAG := "user://ad_check"
const FRESH_MS := 55 * 60 * 1000   # a loaded ad is dropped and loaded again after this (Google: they expire in an hour)
## Google's own test units (developers.google.com/admob/android/test-ads): what a debug build always plays, so no
## one testing it can touch a real ad (AdMob suspends accounts that play their own; owner, 28 Nov: "it should not
## go wrong").
const TEST_UNITS := {"android_unit": "ca-app-pub-3940256099942544/5224354917",   # not-ui (an ad unit)
	"android_unit_short": "ca-app-pub-3940256099942544/5354046379"}   # not-ui (an ad unit)

var config := {}
var _ad: RewardedAd
var _short: RewardedInterstitialAd   # the shorter format (a rewarded interstitial), for the gift ladder
var _loading := false
var _loading_short := false
var _on_reward := Callable()
var _ads_ready := false   # AdMob said it is ready (MobileAds.initialize's listener)
var _started := false     # ads were started (once: by the consent step's answer, or its time limit)
var _retry: Timer
## The emulator's ad check (tools/ad_check.sh; a debug build with user://ad_check): the EU consent form, then
## each format played once, each step written to the log as "ADCHECK ...".
var _check := OS.is_debug_build() and FileAccess.file_exists(CHECK_FLAG)
var _checked := {}        # the formats played in the check
var _ad_at := 0           # when each was loaded (Time.get_ticks_msec)
var _short_at := 0


## Whether an ad is loaded and can play now (one loaded too long ago is dropped first: it would not play).
func loaded() -> bool:
	var now := Time.get_ticks_msec()
	if _ad != null and now - _ad_at > FRESH_MS:
		_used()
	if _short != null and now - _short_at > FRESH_MS:
		_used_short()
	return _ad != null or _short != null


## The unit to load: data/ads.json's, or Google's test unit in a debug build.
func unit_of(key: String) -> String:
	if OS.is_debug_build():
		return str(TEST_UNITS.get(key, ""))
	return str(config.get(key, ""))


## Whether the player must be able to change what they agreed to about ads (the EU, the UK): Settings shows
## "Privacy choices" then (Google's rule for its consent form).
func privacy_required() -> bool:
	return UserMessagingPlatform.consent_information.get_privacy_options_requirement_status() \
		== ConsentInformation.PrivacyOptionsRequirementStatus.REQUIRED


## Google's form to change those choices; `done` runs when it closes.
func show_privacy(done: Callable) -> void:
	UserMessagingPlatform.show_privacy_options_form(func(_e: FormError) -> void: done.call())


## Plays a loaded ad; `on_reward` runs only once it was watched to the end. `short` asks for the shorter format
## (the gift ladder's: the player has already chosen it on a button that says what it gives, which is the opt-in
## Google's policy asks of that format); whichever is loaded plays when the one asked for is not.
func play(on_reward: Callable, short := false) -> void:
	if not loaded():
		return
	_on_reward = on_reward
	var listener := OnUserEarnedRewardListener.new()
	listener.on_user_earned_reward = func(_item: RewardedItem) -> void:
		if _on_reward.is_valid():
			_on_reward.call()
		_on_reward = Callable()
	if _short != null and (short or _ad == null):
		_short.show(listener)
	else:
		_ad.show(listener)


func ask_consent() -> void:
	if OS.is_debug_build():   # (the ad check's first line: whether it found its flag, and where it looked)
		print("ADCHECK flag %s in %s" % [_check, OS.get_user_data_dir()])   # not-ui (the ad check's log)
	var info := UserMessagingPlatform.consent_information
	var asking := ConsentRequestParameters.new()
	if _check:   # (the check plays a player in the EU: the form must come)
		info.reset()
		asking.consent_debug_settings = ConsentDebugSettings.new()
		asking.consent_debug_settings.debug_geography = DebugGeography.Values.EEA
	get_tree().create_timer(CONSENT_SECONDS).timeout.connect(func() -> void:
		if _started:
			return
		_note("consent never answered: status %d" % info.get_consent_status())   # not-ui (the ad check's log)
		var st := info.get_consent_status()
		if st == info.ConsentStatus.NOT_REQUIRED or st == info.ConsentStatus.OBTAINED:
			_go()   # (allowed without the form: Google's own rule for when ads may be asked for)
		else:
			_note("no ads: consent required and not given"))   # not-ui (the ad check's log)
	info.update(asking, func() -> void:
		var status := "consent status %d form %s"   # not-ui (the ad check's log)
		_note(status % [info.get_consent_status(), info.get_is_consent_form_available()])
		if info.get_is_consent_form_available() \
				and info.get_consent_status() == info.ConsentStatus.REQUIRED:
			UserMessagingPlatform.load_consent_form(
				func(form: ConsentForm) -> void:
					_note("consent form shown")   # not-ui (the ad check's log)
					form.show(func(_e: FormError) -> void:
						_note("consent given, privacy choices required %s" % privacy_required())   # not-ui (the ad check's log)
						_go()),
				func(e: FormError) -> void:
					_note("consent form failed to load %d %s" % [e.error_code, e.message])   # not-ui (the ad check's log)
					_go())
		else:
			_go(),
		func(e: FormError) -> void:
			_note("consent update failed %d %s" % [e.error_code, e.message])   # not-ui (the ad check's log)
			_go())


## Ads start once, whichever comes first: the consent step's answer, or its time limit where consent allows.
func _go() -> void:
	if _started:
		return
	_started = true
	_start()


func _start() -> void:
	var rc := RequestConfiguration.new()
	rc.max_ad_content_rating = str(config.get("max_content_rating", "PG"))   # not-ui (an AdMob rating)
	MobileAds.set_request_configuration(rc)
	# Ads load only once AdMob says it is ready (Google's order: a load before it crashed the game on Android 16,
	# start check 28 Nov), and only from the level the offers start at (a new farm loads none: a lighter start).
	var ready_now := OnInitializationCompleteListener.new()
	ready_now.on_initialization_complete = func(_status: InitializationStatus) -> void:
		_note("ads ready")   # not-ui (the ad check's log)
		_ads_ready = true
		_load()
	MobileAds.initialize(ready_now)
	_retry = Timer.new()
	_retry.wait_time = RETRY_SECONDS
	_retry.one_shot = true
	_retry.timeout.connect(func() -> void:
		_load()
		_load_short())
	add_child(_retry)


func _load() -> void:
	if not _ads_ready or _ad != null or _loading:
		return
	if Game.level() < Balance.i("ads.min_level"):
		_retry.start()   # (no offers yet: look again in a minute)
		return
	_note("loading rescue")   # not-ui (the ad check's log)
	_loading = true
	var cb := RewardedAdLoadCallback.new()
	cb.on_ad_loaded = func(ad: RewardedAd) -> void:
		_loading = false
		_ad = ad
		_ad_at = Time.get_ticks_msec()
		_note("loaded rescue")   # not-ui (the ad check's log)
		_check_play(false)
		_load_short()   # (one load at a time: the shorter format after the rewarded one)
		var screen := FullScreenContentCallback.new()
		screen.on_ad_dismissed_full_screen_content = _used
		screen.on_ad_failed_to_show_full_screen_content = func(_e: AdError) -> void: _used()
		ad.full_screen_content_callback = screen
	cb.on_ad_failed_to_load = func(e: LoadAdError) -> void:
		_note("failed rescue %s" % e.message)   # not-ui (the ad check's log)
		_loading = false
		_retry.start()   # (no fill or offline: try again in a minute)
	RewardedAdLoader.new().load(unit_of("android_unit"), AdRequest.new(), cb)   # not-ui (a key)


func _load_short() -> void:
	if not _ads_ready or Game.level() < Balance.i("ads.min_level"):
		return
	var unit := unit_of("android_unit_short")   # not-ui (a key)
	if str(config.get("android_unit_short", "")) == "" or _short != null or _loading_short:
		return
	_loading_short = true
	var cb := RewardedInterstitialAdLoadCallback.new()
	cb.on_ad_loaded = func(ad: RewardedInterstitialAd) -> void:
		_loading_short = false
		_short = ad
		_short_at = Time.get_ticks_msec()
		_note("loaded gift")   # not-ui (the ad check's log)
		_check_play(true)
		var screen := FullScreenContentCallback.new()
		screen.on_ad_dismissed_full_screen_content = _used_short
		screen.on_ad_failed_to_show_full_screen_content = func(_e: AdError) -> void: _used_short()
		ad.full_screen_content_callback = screen
	cb.on_ad_failed_to_load = func(e: LoadAdError) -> void:
		_note("failed gift %s" % e.message)   # not-ui (the ad check's log)
		_loading_short = false
		_retry.start()
	RewardedInterstitialAdLoader.new().load(unit, AdRequest.new(), cb)


func _used_short() -> void:
	if _short != null:
		_short.destroy()
	_short = null
	_note("closed gift")   # not-ui (the ad check's log)
	_load_short()


func _used() -> void:
	if _ad != null:
		_ad.destroy()
	_ad = null
	_note("closed rescue")   # not-ui (the ad check's log)
	_load()
	if _short != null:
		_check_play(true)


## In the ad check: plays each format once as it loads (the rescue first), noting the reward.
func _check_play(short: bool) -> void:
	var which := "gift" if short else "rescue"   # not-ui (log words)
	if not _check or _checked.has(which) or (short and not _checked.has("rescue")):
		return
	if _on_reward.is_valid():   # (another is playing: try when it is done)
		return
	_checked[which] = true
	_note("playing " + which)   # not-ui (the ad check's log)
	play.call_deferred(func() -> void: _note("reward " + which), short)   # not-ui (the ad check's log)


## A line for the ad check's log (nothing outside it).
func _note(what: String) -> void:
	if _check:
		print("ADCHECK ", what)   # not-ui (a log line)
