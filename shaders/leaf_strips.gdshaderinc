// How a corner of a trimmed leaf card says where on its card it lies (LeafCull.on_card, whose WHOLE is STRIP_WHOLE here:
// test 957). A card's first strip has STRIP_WHOLE added, twice on a far side, so it also knows the whole card's corner; its
// other strips have it taken off; a card that was never trimmed has plain 0..1.
const float STRIP_WHOLE = 2.0;

// Where a corner kept as `uv` lies on its card, 0..1 (x, y), and whether it folds away (z: 1). `whole`: the card is drawn
// whole, by its first strip alone.
vec3 strip_on_card(vec2 uv, bool whole) {
	if (uv.x > STRIP_WHOLE * 0.75) {
		vec2 side = step(vec2(STRIP_WHOLE * 1.75), uv);
		return vec3(whole ? side : uv - STRIP_WHOLE * (1.0 + side), 0.0);
	}
	if (uv.x < -STRIP_WHOLE * 0.25) {
		return vec3(uv + STRIP_WHOLE, whole ? 1.0 : 0.0);
	}
	return vec3(uv, 0.0);
}
