shader_type sky;
render_mode disable_fog;

// Colours in this sky are scene-linear, before the farm's ACES tone mapping.
// phase = daylight, rain cover, pink/gold hour, blue hour.
uniform vec4 phase = vec4(1.0, 0.0, 0.0, 0.0);
uniform vec3 sun_dir = vec3(-0.4, 0.74, -0.54);
uniform vec3 moon_dir = vec3(0.0, 0.4, -0.9165);
uniform float moon_radius = 0.044;
uniform float breeze = 0.0;
uniform vec3 valley : source_color = vec3(0.70, 0.77, 0.67);

vec3 hash_cell(vec2 p) {
	vec3 h = fract(p.xyx * vec3(0.1031, 0.1030, 0.0973));
	h += dot(h, h.yzx + 33.33);
	return fract((h.xxy + h.yzz) * h.zyx);
}

float grain(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f*f*(3.0 - 2.0*f);
	return mix(mix(hash_cell(i).x, hash_cell(i + vec2(1,0)).x, u.x),
		mix(hash_cell(i + vec2(0,1)).x, hash_cell(i + vec2(1,1)).x, u.x), u.y);
}

// Stereographic sky coordinates: no longitude seam and no pole fan. Cell
// centres stay away from their edges, so a star never gets sliced in two.
vec3 stars(vec2 p, float footprint) {
	vec3 seed = hash_cell(floor(p));
	vec2 v = fract(p) - (seed.xy * 0.72 + 0.14);
	float r = length(v);
	float bright = smoothstep(0.93, 1.0, seed.z);
	float radius = 0.012 + 0.035 * bright;
	float aa = min(0.065, footprint * 0.65);
	float star = 1.0 - smoothstep(radius - aa, radius + aa, r);
	float glow = max(0.0, 1.0 - r * 7.5);
	float tips = (1.0 - smoothstep(0.0, aa + 0.010, min(abs(v.x), abs(v.y)))) * glow;
	float pulse = 0.90 + 0.10 * sin(seed.x * 27.0 + breeze * (0.72 + seed.y));
	float light = star * (0.27 + bright * 1.8) + bright * (glow * glow * 0.49 + tips * 1.1);
	return mix(vec3(0.60, 0.80, 1.0), vec3(1.0, 0.82, 0.54), seed.y) *
		(light * pulse * smoothstep(0.55, 0.79, seed.z));
}

vec3 moon(vec3 sky_col, vec3 ray, float night) {
	float r = length(ray - moon_dir) / moon_radius;
	float aura = exp(-0.55 * r) * 0.30 + exp(-abs(r - 0.9) * 2.8) * 0.45;
	vec3 result = sky_col + vec3(0.82, 0.81, 0.70) * aura * night;
	if (r < 1.04) {
		vec3 right = normalize(cross(moon_dir, vec3(0.0, 1.0, 0.0)));
		vec2 p = vec2(dot(ray, right), dot(ray, cross(right, moon_dir))) / moon_radius;
		// Large soft seas and a single rim echo the postage-stamp moon in the letter.
		float seas = smoothstep(0.37, 0.70, grain(p * 3.9 + 4.0) * 0.68 + grain(p * 8.0 - 2.0) * 0.32);
		float crater = length(p - vec2(0.27, -0.36));
		float rim = 1.0 - smoothstep(0.012, 0.045, abs(crater - 0.13));
		vec3 face = mix(vec3(2.4, 2.0, 1.26), vec3(1.0, 0.94, 0.72), seas);
		face *= 1.0 + rim * 0.21 - smoothstep(0.76, 1.0, r) * 0.25;
		result = mix(result, face, (1.0 - smoothstep(0.982, 1.017, r)) * night);
	}
	return result;
}

// Two ridgelines in the distance conceal the abrupt cut from land into sky.
// They are only a silhouette, not another traversable ring of terrain.
vec3 ridges(vec3 col, vec3 ray, float day, float warm) {
	vec2 d = ray.xz;
	float distant = 0.053 + grain(d * 3.7 + 17.0) * 0.095 + grain(d * 13.5) * 0.030;
	float near_ridge = 0.003 + grain(d * 5.7 - 3.5) * 0.074 + grain(d * 31.0) * 0.018;
	vec3 haze = mix(vec3(0.047, 0.078, 0.16), vec3(0.31, 0.47, 0.53), day);
	haze = mix(haze, vec3(0.56, 0.32, 0.29), warm * 0.48);
	col = mix(col, haze, (1.0 - smoothstep(distant - 0.003, distant + 0.002, ray.y)) * 0.77);
	vec3 hill = mix(vec3(0.017, 0.04, 0.068), vec3(0.17, 0.31, 0.29), day);
	col = mix(col, hill, (1.0 - smoothstep(near_ridge - 0.002, near_ridge + 0.002, ray.y)) * 0.83);
	return mix(valley, col, smoothstep(-0.26, -0.015, ray.y));
}

void sky() {
	if (AT_CUBEMAP_PASS || EYEDIR.y < -0.26) {
		COLOR = valley;
	} else {
		vec3 d = EYEDIR;
		float day = phase.x;
		float rain = phase.y;
		float warm = phase.z * (1.0 - rain);
		float blue = phase.w * (1.0 - rain);
		float h = max(d.y, 0.0);
		float high = smoothstep(0.04, 0.98, h);
		float towards_sun = max(dot(d, sun_dir), 0.0);
		float sun_glow = pow(towards_sun, 6.0);
		vec3 top = mix(vec3(0.006, 0.012, 0.046), vec3(0.054, 0.31, 0.68), day);
		vec3 mid = mix(vec3(0.031, 0.068, 0.19), vec3(0.19, 0.57, 0.92), day);
		vec3 low = mix(vec3(0.16, 0.19, 0.37), vec3(0.96, 1.09, 0.94), day);
		top = mix(top, vec3(0.075, 0.12, 0.31), warm);
		mid = mix(mid, vec3(0.68, 0.32, 0.39), warm);
		low = mix(low, vec3(1.70, 0.73, 0.31), warm);
		mid = mix(mid, vec3(0.108, 0.125, 0.41), blue);
		low = mix(low, vec3(0.61, 0.27, 0.41), blue);
		vec3 col = mix(low, mid, smoothstep(0.02, 0.40, h));
		col = mix(col, top, high);
		col = mix(col, mix(vec3(0.024, 0.055, 0.106), vec3(0.34, 0.47, 0.63), day) *
			(1.22 - high * 0.69), rain);
		float night = (1.0 - smoothstep(0.015, 0.38, day)) * (1.0 - rain);
		if (night > 0.0) {
			vec2 chart = d.xz / (1.0 + h);
			float dust = grain(chart * 7.2) * 0.70 + grain(chart * 20.0) * 0.30;
			float river = dot(d, vec3(0.71, -0.62, -0.33)) + (dust - 0.5) * 0.30;
			float milky = exp(-river * river * 32.0);
			float clear_air = night * smoothstep(0.085, 0.32, h);
			col += vec3(0.065, 0.058, 0.135) * (milky * dust * clear_air);
			vec2 p = chart * 30.0;
			float aa = length(fwidth(p)) * 0.70;
			col += (stars(p, aa) + stars(p * 2.47 + 7.5, aa * 2.47) *
				(0.064 + milky * 0.36)) * clear_air;
			col = moon(col, d, night);
		}
		float sunshine = smoothstep(-0.045, 0.09, sun_dir.y) * (1.0 - rain);
		float disc = 1.0 - smoothstep(0.035, 0.040, length(d - sun_dir));
		col += vec3(1.0, 0.74, 0.37) * sunshine * (0.54 * sun_glow +
			1.2 * pow(towards_sun, 150.0) + 4.0 * disc);

		// A slow bank of clouds with a second lit edge, thinner towards the zenith.
		vec2 uv = d.xz / (h + 0.26) * 2.6 + vec2(breeze * 0.013, 0.0);
		float cloud = grain(uv * .92) * 0.53 + grain(uv * 2.6 + 3.7) * 0.34 + grain(uv * 5.9) * 0.13;
		cloud += rain * 0.18 - high * 0.055;
		float density = smoothstep(0.535, 0.635, cloud) * smoothstep(0.075, 0.20, h);
		float edge = 1.0 - smoothstep(0.56, 0.63, cloud);
		vec3 vapour = mix(vec3(0.055, 0.090, 0.19), vec3(0.58, 0.72, 0.78), day);
		vapour = mix(vapour, vec3(0.72, 0.34, 0.32), warm);
		vapour += mix(vec3(0.035, 0.041, 0.08), vec3(0.30, 0.24, 0.16), day) *
			edge * (0.38 + sun_glow * 0.91 + warm * 0.26);
		vapour = mix(vapour, mix(vec3(0.014, 0.030, 0.063), vec3(0.16, 0.23, 0.32), day) *
			(1.65 - cloud), rain);
		// In daylight, let the cloud itself hold two pigment washes. The soft
		// ink edge follows the world-space cloud field, never the camera.
		// Keep the moon, stars and overcast gradients out of this treatment.
		float paper_air = smoothstep(0.16, 0.67, day) * (1.0 - rain) * smoothstep(0.09, 0.21, h);
		float cloud_aa = clamp(fwidth(cloud) * 1.20, 0.003, 0.025);
		float hem = smoothstep(0.543 - cloud_aa, 0.543 + cloud_aa, cloud) *
			(1.0 - smoothstep(0.571 - cloud_aa, 0.571 + cloud_aa, cloud));
		float paper_core = smoothstep(0.625 - cloud_aa, 0.625 + cloud_aa, cloud);
		vapour = mix(vapour, vec3(0.37, 0.43, 0.53), hem * paper_air * (0.16 - warm * 0.05));
		vapour += mix(vec3(0.075, 0.073, 0.06), vec3(0.13, 0.07, 0.038), warm) * paper_core * paper_air;
		float cover = mix(0.50, 0.79, day) * (1.0 - 0.52 * sun_glow * sunshine);
		col = mix(col, vapour, density * mix(cover, 0.87, rain));
		if (h < 0.2) {
			col = ridges(col, d, day, warm);
		}
		COLOR = col;
	}
}
