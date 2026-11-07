shader_type canvas_item;
// The chart's ground (Scenes/Map/DESIGN.md: "The chart (2026-11-06)"): the hex map's own environment tiles laid
// on the hidden hex lattice they tile on, the environment taken from the chart's lattice point under the pixel,
// looked up a few pixels off so a border frays. Worked out per world pixel (floor(world), as the backdrop is),
// so it is as coarse as the art at every zoom. Where the chart is not lit, nothing: the backdrop's fog shows.
// `ChartView` swaps the axes for an upright window; the lattice and the wobble stay in screen pixels so no
// picture is turned. AI-sprites-generator/chart.py is the same arithmetic for the previews.

uniform sampler2D atlas : filter_nearest;
// Each environment tile's top-left in the atlas: legend index * 6 + variant (v1 v2 v3 accent accent2 accent3).
uniform vec2 tiles[36];
// One texel a tile (16 px) from `origin`: the environment's legend index + 1, 0 where no land is made.
uniform sampler2D env_map : filter_nearest;
// Charted light in r, seen in g, one texel a cell of the light (48 px, ChartView.LIGHT_TILES tiles) from
// `light_origin`.
uniform sampler2D light_map : filter_nearest;
uniform ivec2 light_origin;
uniform ivec2 light_size;
uniform ivec2 origin;
uniform ivec2 map_size;
uniform bool tall = false;
// The standing wall's line, in chart pixels of depth; negative while none stands in made land.
uniform float wall_at = -1.0;
uniform sampler2D waste : filter_nearest, repeat_enable;
uniform sampler2D band_down : filter_nearest, repeat_enable;
uniform sampler2D band_across : filter_nearest, repeat_enable;

const float TILE = 16.0;
const float LIGHT_CELL = 48.0;
const float ACCENT_CHANCE = 0.1;
const float WOBBLE = 7.0;
const float WOBBLE_SCALE = 9.0;
// The light is metaballs (the user's, 2026-11-06): every lit point nearby adds a soft bump, (1 - (d/R)^2)^2
// out to LIGHT_REACH pixels, scaled by how far it has opened, and land shows where the sum passes a half. A
// lone point lights a patch about 30 px round; points side by side fill the land between solid, so the
// uncovered land is one blob with a round edge, never a ring of circles with fog between.
const float LIGHT_REACH = 56.0;
// How far noise pushes the edge in and out, as a share of the sum, and the band it dithers over.
const float LIGHT_WANDER = 0.22;
const float LIGHT_SOFT = 0.12;
const vec3 GREY = vec3(0.471, 0.463, 0.549);
const float BAYER[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

varying vec2 world;

void vertex() {
	world = VERTEX;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float corner(vec2 i, vec2 p) {
	float a = hash(i) * 6.2831853;
	return dot(vec2(cos(a), sin(a)), p - i);
}

// The backdrop's gradient noise, about -0.7..0.7.
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(corner(i, p), corner(i + vec2(1.0, 0.0), p), u.x),
			mix(corner(i + vec2(0.0, 1.0), p), corner(i + vec2(1.0, 1.0), p), u.x), u.y);
}

// Screen pixels to chart pixels (depth, lateral): ChartView.place's inverse.
vec2 to_chart(vec2 p) {
	return tall ? vec2(-p.y, p.x) : p;
}

float roll(vec2 hex) {
	return hash(hex + vec2(0.37, 0.71));
}

void fragment() {
	vec2 px = floor(world);
	float b = BAYER[int(mod(px.y, 4.0)) * 4 + int(mod(px.x, 4.0))] / 16.0 - 0.5;
	vec2 at = to_chart(px + 0.5);

	// Lit, seen or neither: the metaballs of the nearest lattice points, each bump scaled by how far its patch
	// has opened (ChartView's LIFT_TIME), so a newly seen patch grows out of the fog.
	vec2 lattice = (at - LIGHT_CELL * 0.5) / LIGHT_CELL;
	ivec2 nearest = ivec2(floor(lattice + 0.5));
	vec2 field = vec2(0.0);
	for (int dx = -1; dx <= 1; dx++) {
		for (int dy = -1; dy <= 1; dy++) {
			ivec2 q = nearest + ivec2(dx, dy);
			ivec2 t = q - light_origin;
			if (t.x < 0 || t.y < 0 || t.x >= light_size.x || t.y >= light_size.y) {
				continue;
			}
			float d = length(lattice - vec2(q)) * LIGHT_CELL / LIGHT_REACH;
			float bump = max(0.0, 1.0 - d * d);
			field += texelFetch(light_map, t, 0).rg * bump * bump;
		}
	}
	float wander = (noise(px / 16.0) * 0.75 + noise(px / 6.0 + 9.1) * 0.25) * LIGHT_WANDER * 1.4;
	vec2 light = clamp((field + wander - 0.5) / LIGHT_SOFT + 0.5, 0.0, 1.0);
	float wobble = 0.0;
	if (light.g * 1.4 - 0.2 + wobble < b + 0.5) {
		discard;
	}

	// The environment: the lattice point a few pixels off, so borders fray.
	vec2 off = vec2(noise(px / WOBBLE_SCALE), noise(px / WOBBLE_SCALE + vec2(31.7, 7.3))) * WOBBLE * 1.4 + b * 2.0;
	ivec2 point = ivec2(floor(to_chart(px + 0.5 + off) / TILE)) - origin;
	if (point.x < 0 || point.y < 0 || point.x >= map_size.x || point.y >= map_size.y) {
		discard;
	}
	int env = int(round(texelFetch(env_map, point, 0).r * 255.0)) - 1;
	if (env < 0) {
		discard;
	}

	// The hex of the lattice under the pixel, and the pixel in its tile (hexlib.wrap).
	vec2 p = px + 4000.0;
	float j = floor(p.y / 48.0);
	float ly = p.y - 48.0 * j;
	float lx = mod(p.x - 28.0 * j, 56.0);
	if (ly >= 64.0 || texelFetch(atlas, ivec2(tiles[0]) + ivec2(int(lx), int(ly)), 0).a < 0.5) {
		j -= 1.0;
		ly = p.y - 48.0 * j;
		lx = mod(p.x - 28.0 * j, 56.0);
	}
	vec2 hex = vec2((p.x - 28.0 * j - lx) / 56.0, j);
	// An accent where this hex rolls lowest of its six neighbours and under the chance, as on the hex map.
	float mine = roll(hex);
	bool accent = mine < ACCENT_CHANCE;
	vec2 around[6] = vec2[6](vec2(1.0, 0.0), vec2(-1.0, 0.0), vec2(0.0, 1.0), vec2(0.0, -1.0), vec2(1.0, -1.0),
			vec2(-1.0, 1.0));
	for (int k = 0; k < 6; k++) {
		accent = accent && roll(hex + around[k]) > mine;
	}
	int variant = int(floor(hash(hex + vec2(11.3, 5.9)) * 3.0)) + (accent ? 3 : 0);
	vec3 colour = texelFetch(atlas, ivec2(tiles[env * 6 + variant]) + ivec2(int(lx), int(ly)), 0).rgb;

	// Past the standing wall, its wasteland; on its line, the band.
	if (wall_at >= 0.0) {
		float d = at.x - wall_at;
		if (d > 14.0) {
			colour = texelFetch(waste, ivec2(mod(px, vec2(textureSize(waste, 0)))), 0).rgb;
		}
		if (abs(d) < 24.0) {
			vec4 band = tall
					? texelFetch(band_across, ivec2(int(mod(px.x, 144.0)), int(px.y + wall_at + 24.0)), 0)
					: texelFetch(band_down, ivec2(int(px.x - wall_at + 24.0), int(mod(px.y, 144.0))), 0);
			if (band.a > 0.5) {
				colour = band.rgb;
			}
		}
	}
	if (light.r * 1.4 - 0.2 + wobble < b + 0.5) {
		colour = mix(colour, GREY, 0.45);   // seen, not charted: greyed as FogOverlay greys an uncharted hex
	}
	COLOR = vec4(colour, 1.0);
}
