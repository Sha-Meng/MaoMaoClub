shader_type canvas_item;

// 低明度向蓝绿偏移，高光收进奶油色；保留毛色、液体与抽猫染色差异。
void fragment() {
	vec3 rgb = COLOR.rgb;
	float value = dot(rgb, vec3(0.299, 0.587, 0.114));
	float band = floor(value * 15.0 + 0.5) / 15.0;
	vec3 paint = mix(vec3(value), rgb, 0.84) + (band - value) * 0.45;
	paint = mix(vec3(0.105, 0.165, 0.18), paint, 0.80 + 0.20 * value);
	paint *= mix(vec3(0.98, 1.03, 1.04), vec3(1.04, 1.0, 0.90), value);
	COLOR.rgb = clamp(paint, vec3(0.0), vec3(1.0));
}
