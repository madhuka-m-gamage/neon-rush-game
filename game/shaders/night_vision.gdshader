shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform float boot_flash : hint_range(0.0, 1.0) = 0.0;
uniform float time_sec = 0.0;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 px = SCREEN_PIXEL_SIZE;
	vec4 src = texture(screen_texture, uv);

	if (intensity <= 0.001) {
		COLOR = src;
	} else {
		// Sample immediate neighbors for subtle phosphor bloom & wireframe edge amplification
		vec3 n_u = texture(screen_texture, uv + vec2(0.0, -px.y * 1.6)).rgb;
		vec3 n_d = texture(screen_texture, uv + vec2(0.0, px.y * 1.6)).rgb;
		vec3 n_l = texture(screen_texture, uv + vec2(-px.x * 1.6, 0.0)).rgb;
		vec3 n_r = texture(screen_texture, uv + vec2(px.x * 1.6, 0.0)).rgb;
		vec3 blur = (n_u + n_d + n_l + n_r) * 0.25;

		// Edge magnitude boosts neon wireframes and hazard brackets crisply
		float edge = length(src.rgb - blur) * 1.45;

		// Luminance + thermal heat emphasis (reds/oranges/bright highlights glow hottest)
		float luma = dot(src.rgb, vec3(0.299, 0.587, 0.114));
		float blur_luma = dot(blur, vec3(0.299, 0.587, 0.114));
		float heat = max(src.r - src.b * 0.35, 0.0) * 0.42 + max(src.g - 0.55, 0.0) * 0.30;

		// Night-vision gain curve: lifts dark shadows while keeping high-contrast neon lines bright
		float signal = clamp(pow(luma + 0.03, 0.78) * 1.18 + blur_luma * 0.28 + edge * 0.55 + heat, 0.0, 1.35);

		// Tactical phosphor-green thermal color ramp
		vec3 shadow_col = vec3(0.008, 0.042, 0.016);
		vec3 mid_col = vec3(0.075, 0.56, 0.18);
		vec3 bright_col = vec3(0.42, 1.0, 0.48);
		vec3 hot_col = vec3(0.86, 1.0, 0.84);

		vec3 nvg_rgb;
		if (signal < 0.55) {
			nvg_rgb = mix(shadow_col, mid_col, signal / 0.55);
		} else if (signal < 0.95) {
			nvg_rgb = mix(mid_col, bright_col, (signal - 0.55) / 0.40);
		} else {
			nvg_rgb = mix(bright_col, hot_col, clamp((signal - 0.95) / 0.40, 0.0, 1.0));
		}

		// Subtle CRT horizontal scanlines
		float screen_h = 1.0 / max(px.y, 0.0001);
		float scanline = 0.92 + 0.08 * sin(uv.y * screen_h * 1.55);
		nvg_rgb *= scanline;

		// Faint rolling phosphor refresh sweep bar
		float sweep_y = fract(time_sec * 0.24);
		float sweep_dist = abs(uv.y - sweep_y);
		float sweep_band = smoothstep(0.07, 0.0, sweep_dist);
		nvg_rgb += vec3(0.02, 0.09, 0.03) * sweep_band;

		// Fine animated NVG sensor grain
		float grain = (hash12(floor(uv * vec2(480.0, 270.0)) + fract(time_sec * 17.3)) - 0.5) * 0.045;
		nvg_rgb += vec3(grain * 0.35, grain, grain * 0.4);

		// Tactical optic vignette (gentle so highway edges and side alleys stay clearly visible)
		vec2 centered = (uv - vec2(0.5)) * vec2(1.18, 1.05);
		float vig = 1.0 - smoothstep(0.46, 0.92, length(centered)) * 0.42;
		nvg_rgb *= vig;

		// Brief phosphor surge flash on power-on
		nvg_rgb += vec3(0.28, 0.72, 0.34) * boot_flash * 0.55;

		vec3 final_rgb = mix(src.rgb, clamp(nvg_rgb, 0.0, 1.0), intensity);
		COLOR = vec4(final_rgb, src.a);
	}
}
