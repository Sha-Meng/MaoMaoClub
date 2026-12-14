shader_type canvas_item;
render_mode unshaded;

uniform float night : hint_range(0.0, 1.0) = 1.0;

// 光源按 480 × 270 原画像素定位：融合赛博电光青/霓虹粉氛围与吧台暖琥珀酒光。
float pool(vec2 pos, vec2 radius) {
	vec2 d = pos / radius;
	float falloff = max(0.0, 1.0 - dot(d, d));
	return falloff * falloff;
}

void fragment() {
	vec2 p = floor(UV / TEXTURE_PIXEL_SIZE) + 0.5;
	vec3 base = COLOR.rgb;
	float lamp_dx = min(abs(p.x - 196.0), min(abs(p.x - 240.0), abs(p.x - 284.0)));
	float candle_dx = min(abs(p.x - 76.0), min(abs(p.x - 240.0), abs(p.x - 404.0)));
	vec2 lamp = vec2(lamp_dx, p.y - 38.0);
	vec2 candle = vec2(candle_dx, p.y - 202.0);
	float pulse = 0.95 + 0.05 * sin(4.5 * TIME + p.x * 0.03);
	float warm_pools = pool(lamp, vec2(52.0, 76.0))
		+ pool(candle, vec2(62.0, 52.0)) * pulse
		+ pool(p - vec2(240.0, 118.0), vec2(210.0, 52.0));
	float neon_cyan = pool(p - vec2(138.0, 66.0), vec2(74.0, 60.0)) + pool(p - vec2(342.0, 66.0), vec2(74.0, 60.0));
	float neon_pink = pool(p - vec2(240.0, 48.0), vec2(82.0, 52.0)) + pool(p - vec2(440.0, 52.0), vec2(42.0, 48.0));
	vec3 cyber_shadow = base * vec3(0.68, 0.72, 0.98) + vec3(0.012, 0.014, 0.048);
	vec3 warm_lit = mix(cyber_shadow, base * vec3(1.12, 0.98, 0.88), min(warm_pools, 1.0));
	vec3 color = mix(base, warm_lit, 0.55 * night);
	color += vec3(0.04, 0.16, 0.22) * neon_cyan * (0.25 + 0.55 * night) * pulse;
	color += vec3(0.18, 0.04, 0.14) * neon_pink * (0.25 + 0.55 * night);
	float edge = smoothstep(0.38, 0.78, length(UV - vec2(0.5, 0.46)));
	COLOR.rgb = clamp(color * (1.0 - edge * (0.10 + 0.16 * night)), vec3(0.0), vec3(1.0));
}
