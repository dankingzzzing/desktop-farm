shader_type spatial;

// The cutter keeps vertices in the uncut ingredient's local space. Sample the
// same edible volume on both sides of every cut, including a second oblique cut.
uniform vec3 skin : source_color;
uniform vec3 flesh : source_color;
uniform vec3 accent : source_color;
uniform vec3 to_unit;
uniform float toast : hint_range(0.0, 1.0);
uniform float glaze : hint_range(0.0, 1.0);
uniform float charred : hint_range(0.0, 1.0);
uniform int kind : hint_enum("Meat", "Tomato", "Carrot", "Squash", "Moon squash", "Cabbage", "Berry", "Starberry", "Fish", "Truffle");
const int TOMATO = 1;
const int CARROT = 2;
const int PUMPKIN = 3;
const int MOONPUMPKIN = 4;
const int CABBAGE = 5;
const int BERRY = 6;
const int STARBERRY = 7;
const int FISH = 8;
const int TRUFFLE = 9;
varying vec3 local;

void vertex() {
	local = VERTEX * to_unit;
}

float spot(vec2 p, vec2 size) {
	return 1.0 - smoothstep(0.76, 1.0, length(p / size));
}

float stripe(float coordinate, float width) {
	return 1.0 - smoothstep(width * 0.55, width, abs(coordinate));
}

vec3 peel(float x, float a) {
	float lobe = cos(7.0 * a);
	vec3 c = skin * (0.97 + 0.08 * local.y - 0.035 * lobe);
	if (kind == TOMATO || kind == BERRY || kind == STARBERRY) {
		// Curled green calyx and a warm blush towards the tip.
		c = mix(c, flesh, 0.25 * smoothstep(-0.4, 1.0, x));
		if (kind != TOMATO) {
			float row = x * 4.5;
			vec2 pit = vec2(fract(a * (12.0 / TAU) + 0.5 * floor(row) + 0.5) - 0.5, fract(row) - 0.5);
			c = mix(c, skin * 0.59, spot(pit, vec2(0.18, 0.24)));
			c = mix(c, accent, spot(pit, vec2(0.105, 0.17)) * 0.89);
		}
		float crown = -0.95 + (kind == TOMATO ? 0.13 : 0.20) * pow(0.5 + 0.5 * cos(a * 5.0), 2.0);
		c = mix(c, mix(vec3(0.095, 0.21, 0.038), vec3(0.34, 0.46, 0.08), 0.5 + 0.5 * cos(a * 5.0)), 1.0 - smoothstep(crown, crown + 0.015, x));
	} else if (kind == CARROT) {
		float lines = sin(x * 23.0 + sin(a * 3.0) * 0.48);
		c *= 1.0 - 0.21 * smoothstep(0.84, 1.0, lines) * smoothstep(0.15, 0.87, cos(a * 3.0 + x * 4.0));
		c = mix(c, vec3(0.25, 0.31, 0.03), 1.0 - smoothstep(-0.98, -0.92, x));
	} else if (kind == PUMPKIN || kind == MOONPUMPKIN) {
		c *= 1.14 - 0.17 * lobe - 0.23 * smoothstep(0.61, 1.0, lobe);
		c = mix(c, accent, 0.23 * smoothstep(0.97, 1.0, cos(14.0 * a + 0.6 * x)));
	} else if (kind == CABBAGE) {
		float fold = cos(5.0 * a + x * 2.8);
		c = mix(c * (0.96 + 0.18 * fold), accent, smoothstep(0.94, 1.0, fold) * 0.54);
	} else if (kind == FISH) {
		c = mix(c, accent, 0.40 * smoothstep(0.04, 0.75, -local.y));
		c *= 1.0 - 0.18 * smoothstep(0.86, 1.0, cos(21.0 * x + 1.8 * cos(a * 5.0)));
	} else {
		c *= 0.96 + 0.10 * sin(14.0 * x + 2.7 * sin(a * 4.0));
	}
	return c;
}

vec3 inside(float x, float a, float r) {
	vec3 c = flesh;
	if (kind == TOMATO || kind == PUMPKIN || kind == MOONPUMPKIN) {
		float lobes = kind == TOMATO ? 4.0 : (kind == MOONPUMPKIN ? 5.0 : 3.0);
		float cell = fract(0.5 + a * lobes / TAU + 0.04 * x) - 0.5;
		float ring = kind == TOMATO ? 0.55 : 0.39;
		float pulp = spot(vec2(cell, r - ring), vec2(0.415, 0.305));
		c = mix(c, mix(skin, flesh, 0.32), 0.93 * pulp);
		c = mix(c, accent, 0.47 * (1.0 - smoothstep(0.14, 0.28, r)));
		float seed = spot(vec2(abs(cell) - 0.17, r - ring), vec2(0.060, 0.115));
		c = mix(c, accent, seed);
	} else if (kind == CARROT) {
		float ring = r + 0.027 * cos(a * 8.0);
		c = mix(c, accent, 0.60 * (1.0 - smoothstep(0.39, 0.45, ring)));
		c *= 1.0 - 0.23 * stripe(ring - 0.48, 0.052);
	} else if (kind == CABBAGE) {
		float fold = r * 4.6 + 0.26 * sin(a * 3.0 + r * 7.0) + 0.07 * cos(a * 8.0);
		c = mix(c, skin, 0.55 * smoothstep(0.03, 0.23, r) * stripe(fract(fold) - 0.5, 0.19));
		c = mix(c, accent, 1.0 - smoothstep(0.06, 0.42, r));
	} else if (kind == BERRY || kind == STARBERRY) {
		float heart = r - (kind == STARBERRY ? 0.14 : 0.035) * cos(a * 5.0);
		c = mix(c, accent, 0.85 * (1.0 - smoothstep(0.21, 0.36, heart)));
		c = mix(c, skin, smoothstep(0.42, 0.91, r) * 0.45);
	} else if (kind == TRUFFLE) {
		float vein = sin(8.0 * local.y + 3.0 * cos(7.0 * local.z)) + sin(8.0 * local.z - 5.0 * x);
		c = mix(c, accent, 0.68 * stripe(vein, 0.17));
	} else {
		float grain = local.z + 0.48 * x;
		grain += kind == FISH ? 0.67 * abs(local.y) : 0.12 * sin(8.0 * local.y + 5.0 * x);
		c = mix(c, accent, 0.78 * stripe(fract(grain * 2.6) - 0.5, 0.11));
	}
	return mix(c, skin, smoothstep(0.88, 0.99, r));
}

void fragment() {
	float x = clamp(local.x, -1.0, 1.0);
	float a = atan(local.z, local.y + 0.00001);
	bool fresh = UV.x > 0.5;
	vec3 c;
	if (fresh) {
		// Match Worktop._slice_radius rather than fitting a new circle to each fragment.
		float t = x * 0.5 + 0.5;
		float radius = pow(max(0.001, 1.0 - x * x), 0.48);
		if (kind == CARROT) {
			radius = 0.97917 * pow(1.0 - t, 0.69) * smoothstep(-0.07, 0.11, t);
		} else if (kind == BERRY || kind == STARBERRY) {
			radius *= mix(1.11, 0.65, t);
		}
		float r = length(local.yz) / max(0.077, radius);
		c = inside(x, a, r);
	} else {
		c = peel(x, a);
	}
	// Keep seeds and veins legible; the exposed rim takes colour first.
	float rim = smoothstep(0.45, 1.0, length(local.yz));
	float fleck = sin(dot(local, vec3(11.0, 23.0, 47.0))) * cos(dot(local, vec3(29.0, 13.0, 7.0)));
	float crust = clamp(toast * (0.65 + 0.70 * rim + 0.23 * fleck), 0.0, 1.0);
	vec3 warm = mix(c * vec3(0.85, 0.59, 0.45), vec3(0.29, 0.086, 0.023), 0.58);
	ALBEDO = mix(mix(c, warm, crust), vec3(0.037, 0.019, 0.009), charred);
	ROUGHNESS = clamp((fresh ? 0.43 : 0.51) + 0.24 * crust + 0.14 * charred - 0.29 * glaze, 0.17, 0.85);
}
