shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform vec4 tint : source_color = vec4(1.0, 0.88, 0.66, 1.0);
uniform vec4 accent : source_color = vec4(1.0, 0.57, 0.22, 1.0);
uniform float phase : hint_range(0.0, 1.0) = 0.0;
uniform float opacity : hint_range(0.0, 1.0) = 1.0;
uniform float tail_length = 0.38;

void fragment() {
	float age = phase - UV.x;
	float trail = smoothstep(-0.018, 0.02, age)
		* (1.0 - smoothstep(tail_length * 0.35, tail_length, age));
	float rim = exp(-pow((UV.y - 0.14) * 12.0, 2.0));
	float inner_ribbon = exp(-pow((UV.y - 0.53 - 0.055 * sin(UV.x * 39.0)) * 17.0, 2.0));
	float tip = exp(-pow((age - 0.035) * 18.0, 2.0));
	float body = (1.0 - smoothstep(0.14, 0.98, UV.y)) * 0.61;
	vec2 fleck_grid = vec2(UV.x * 46.0, UV.y * 5.0);
	vec2 cell = floor(fleck_grid);
	float offset = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
	vec2 spark_uv = (fract(fleck_grid) - vec2(0.5, mix(0.3, 0.7, offset))) * vec2(0.9, 2.8);
	float spark = (1.0 - smoothstep(0.09, 0.33, length(spark_uv)))
		* step(0.56, offset) * smoothstep(0.04, 0.13, age);
	vec3 color = mix(accent.rgb, tint.rgb, body + 0.3 * inner_ribbon);
	color = mix(color, vec3(1.0, 0.98, 0.89), clamp(rim + tip * 0.32 + spark, 0.0, 1.0));
	ALBEDO = color;
	EMISSION = color * (rim * 0.26 + tip * 0.17);
	ALPHA = clamp(body + rim * 0.82 + inner_ribbon * 0.58 + spark * 0.78, 0.0, 1.0)
		* trail * opacity * COLOR.a;
}
