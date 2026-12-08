// A find lying in the arena drawn as a slab of its own picture, `thick` of its width deep, turned `turn`
// radians about its upright. Each column is cast through the slab front to back, so the piece's outline
// shows as a darker side as it turns. Columns snap to whole texels, so the turned piece stays pixel art.
// The icon must be a texture of its own, not an atlas region: the cast reads the picture's whole width.
shader_type canvas_item;

uniform float turn = 0.0;
// The slab's depth as a share of the picture's width, and how bright its side is against its face.
uniform float thick = 0.1;
uniform float side_light = 0.6;

const float STEP = 0.25;

varying vec4 tint;

void vertex() {
	// Modulate rides in COLOR here; the fragment samples the texture itself, so it is carried by hand.
	tint = COLOR;
	// The quad widened by half the slab's depth each side: turned, the slab is wider than its face.
	float depth = max(1.0, round(thick / TEXTURE_PIXEL_SIZE.x));
	float grow = ceil(depth / 2.0) * sign(UV.x - 0.5);
	VERTEX.x += grow;
	UV.x += grow * TEXTURE_PIXEL_SIZE.x;
}

void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	float depth = max(1.0, round(thick * size.x));
	// The screen column, in texels from the middle, at its texel's centre.
	float x = floor(UV.x * size.x) + 0.5 - size.x / 2.0;
	float c = cos(turn);
	float s = sin(turn);
	float reach = (size.x + depth) / 2.0;
	vec4 hit = vec4(0.0);
	// Whether the last step was in front of the slab, so a hit came through a face rather than a side.
	bool front = true;
	int steps = int(2.0 * reach / STEP);
	for (int i = 0; i < steps; i++) {
		float z = reach - float(i) * STEP;
		// The view's x and z turned back into the slab's own: u across the picture, w through it.
		float u = x * c - z * s;
		float w = x * s + z * c;
		bool within = abs(w) <= depth / 2.0;
		if (within && abs(u) < size.x / 2.0) {
			vec4 texel = texture(TEXTURE, vec2(u / size.x + 0.5, UV.y));
			if (texel.a > 0.5) {
				float light = front ? mix(side_light, 1.0, abs(c)) : side_light;
				// A side takes the colour a texel further in along the ray, not the outline's, which drew
				// every side nearly black; a sliver with no inside keeps its own.
				vec4 inner = texture(TEXTURE, vec2((u + sign(s)) / size.x + 0.5, UV.y));
				vec3 rgb = (front || inner.a <= 0.5) ? texel.rgb : inner.rgb;
				hit = vec4(rgb * light, texel.a);
				break;
			}
		}
		front = !within;
	}
	COLOR = hit * tint;
}
