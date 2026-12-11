shader_type canvas_item;
// An Enraged elite's rim (`CombatActor._enrage`), drawn by a copy of the fighter behind it: one pixel of
// ember outside the outline, pulsing, and a checkered haze one further out that crawls. Nothing where the
// body is. Every frame it is handed carries RAGE_PAD clear pixels round it, so no ring is cut off.

uniform vec4 cool : source_color = vec4(0.784, 0.196, 0.157, 1.0);
uniform vec4 hot : source_color = vec4(1.0, 0.549, 0.235, 1.0);
uniform vec4 haze_cool : source_color = vec4(0.353, 0.063, 0.094, 1.0);
uniform vec4 haze_hot : source_color = vec4(0.588, 0.118, 0.118, 1.0);
uniform float period = 1.2;
// 0 under Settings.Anim.NONE: the rim stands still at its cool colours.
uniform float alive = 1.0;

// The modulate, which the hit flash and the death's fade work through.
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

float solid(sampler2D tex, vec2 uv) {
	return step(0.5, texture(tex, uv).a);
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	float pulse = alive * (0.5 + 0.5 * sin(TIME * TAU / period));
	float ring1 = max(max(solid(TEXTURE, UV + vec2(px.x, 0.0)), solid(TEXTURE, UV - vec2(px.x, 0.0))),
			max(solid(TEXTURE, UV + vec2(0.0, px.y)), solid(TEXTURE, UV - vec2(0.0, px.y))));
	float ring2 = max(max(max(solid(TEXTURE, UV + vec2(2.0 * px.x, 0.0)), solid(TEXTURE, UV - vec2(2.0 * px.x, 0.0))),
			max(solid(TEXTURE, UV + vec2(0.0, 2.0 * px.y)), solid(TEXTURE, UV - vec2(0.0, 2.0 * px.y)))),
			max(max(solid(TEXTURE, UV + px), solid(TEXTURE, UV - px)),
			max(solid(TEXTURE, UV + vec2(px.x, -px.y)), solid(TEXTURE, UV + vec2(-px.x, px.y)))));
	ivec2 cell = ivec2(floor(UV / px));
	int crawl = int(floor(TIME * 5.0 * alive));
	vec4 colour = vec4(0.0);
	if (solid(TEXTURE, UV) > 0.0) {
		colour = vec4(0.0);
	} else if (ring1 > 0.0) {
		colour = vec4(mix(cool.rgb, hot.rgb, pulse), 1.0);
	} else if (ring2 > 0.0 && (cell.x + cell.y + crawl) % 2 == 0) {
		colour = vec4(mix(haze_cool.rgb, haze_hot.rgb, pulse), 1.0);
	}
	COLOR = colour * tint;
}
