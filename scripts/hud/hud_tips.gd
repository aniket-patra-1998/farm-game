class_name HudTips
extends RefCounted
## Just-in-time tips (owner's pick A, "the first ten minutes", 2 Dec): the first time a player meets a feature after
## the guided start, one short card says the trick that makes it easy, once (kept on the phone: PlayerSettings).
## The verbs come from Game.did (data/events.json); the words from locale/strings.csv.

const SEEN := "tips_seen"   # not-ui: PlayerSettings section
## verb (Game.did) -> [tip key, picture]
const TIPS := {"craft": ["TIP_CRAFT", "ui:basket"], "find": ["TIP_FIND", "ui:album"], "feed": ["TIP_FEED", "ui:feed"],
	"build": ["TIP_DECOR", "ui:move"], "start_craft": ["TIP_RECIPE", "ui:basket"], "fertilize": ["TIP_FERTILIZE",
	"ui:fertilizer"]}

var hud: FarmHud


func _init(owner: FarmHud) -> void:
	hud = owner
	Game.did.connect(_on_did)


func _on_did(verb: String, _subject: String, _n: int) -> void:
	if not TIPS.has(verb) or HudGuide.guiding() or not Game.goals.chains_done.has(HudGuide.CHAIN):
		return
	var tip: Array = TIPS[verb]
	if bool(PlayerSettings.value(SEEN, str(tip[0]), false)):
		return
	PlayerSettings.keep(SEEN, {str(tip[0]): true})
	Game.tell({"title": tr("TIP_TITLE"), "words": tr(str(tip[0])), "picture": str(tip[1]), "merge": "tip"})
