shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix;

uniform vec4 jelly_color : source_color = vec4(0.32, 0.92, 0.56, 1.0);
uniform float wobble_strength = 0.04;
uniform float squash_y = 1.0;
uniform float stretch_x = 1.0;
uniform float eat_pulse = 0.0;
uniform float stealth_alpha = 0.88;
uniform int silhouette_mode = 0; // 0=blob, 1=shadow, 2=mimic_box, 3=crystal, 4=maiden

void vertex() {
	float t = TIME * 5.2;
	float h = clamp(VERTEX.y + 0.5, 0.0, 1.0);
	float sway = sin(t + VERTEX.y * 4.0) * wobble_strength * h;
	VERTEX.x = VERTEX.x * (stretch_x + eat_pulse * 0.14) + sway;
	VERTEX.y = (VERTEX.y + 0.5) * (squash_y + eat_pulse * 0.10) - 0.5;
}

float sd_blob(vec2 p) {
	// 经典 Q 弹圆润果冻轮廓（底平顶圆）
	vec2 q = p - vec2(0.0, -0.06);
	q.x *= 1.0 - 0.18 * clamp(-q.y, 0.0, 0.5);
	return length(q * vec2(1.05, 1.18)) - 0.42;
}

float sd_box(vec2 p, vec2 b) {
	vec2 d = abs(p) - b;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

void fragment() {
	vec2 uv = UV * 2.0 - 1.0; // [-1, 1]
	uv.y = -uv.y; // +Y 向上

	float d = sd_blob(uv);
	if (silhouette_mode == 1) {
		// 暗影毒液系：底部带波浪触须
		float wave = sin(uv.x * 16.0 + TIME * 6.0) * 0.04;
		d = sd_blob(uv + vec2(0.0, wave * clamp(-uv.y + 0.2, 0.0, 1.0)));
	} else if (silhouette_mode == 2) {
		// 拟态系：方正魔导箱/古籍轮廓
		d = sd_box(uv - vec2(0.0, -0.05), vec2(0.38, 0.36)) - 0.05;
	} else if (silhouette_mode == 3) {
		// 晶核系：带菱角结晶尖刺
		vec2 q = abs(uv - vec2(0.0, -0.04));
		d = (q.x * 0.86 + q.y * 0.72) - 0.42;
	} else if (silhouette_mode == 4) {
		// 禁忌美少女系：小裙摆 + 头部 + 双马尾剪影
		float head = length(uv - vec2(0.0, 0.24)) - 0.20;
		float hair_l = length((uv - vec2(-0.24, 0.16)) * vec2(1.2, 0.75)) - 0.13;
		float hair_r = length((uv - vec2(0.24, 0.16)) * vec2(1.2, 0.75)) - 0.13;
		float skirt = sd_box(uv - vec2(0.0, -0.16), vec2(0.26 + clamp(-uv.y, 0.0, 0.35) * 0.35, 0.25)) - 0.04;
		d = min(min(head, skirt), min(hair_l, hair_r));
	}

	if (d > 0.02) {
		discard;
	}

	// 手绘深哥特描边
	float outline = smoothstep(-0.045, -0.012, d);
	// 内部半透明果肉渐变 + 左上角晶莹高光
	float inner_glow = clamp(1.0 - length(uv - vec2(-0.12, 0.14)) * 1.45, 0.0, 1.0);
	float spec = smoothstep(0.11, 0.03, length(uv - vec2(-0.14, 0.17)));
	float rim = smoothstep(-0.16, -0.03, d) * 0.32;

	vec3 base_col = jelly_color.rgb * (0.72 + 0.38 * inner_glow) + vec3(rim);
	base_col = mix(base_col, vec3(1.0, 0.98, 0.95), spec * 0.75);

	// 拟态箱子带一点木纹十字装饰线
	if (silhouette_mode == 2) {
		float cross_bar = step(abs(uv.y + 0.04), 0.045) + step(abs(uv.x), 0.045);
		base_col = mix(base_col, base_col * 0.65, clamp(cross_bar, 0.0, 1.0) * 0.45);
	}

	// Q 萌眼睛（拟态静止时眯眼藏起来）
	float eye_y = silhouette_mode == 4 ? 0.24 : 0.02;
	float eye_l = length((uv - vec2(-0.11, eye_y)) * vec2(1.0, 1.25));
	float eye_r = length((uv - vec2(0.11, eye_y)) * vec2(1.0, 1.25));
	float eyes = 1.0 - smoothstep(0.038, 0.052, min(eye_l, eye_r));
	base_col = mix(base_col, vec3(0.07, 0.05, 0.10), eyes * 0.92);

	vec3 final_col = mix(base_col, vec3(0.08, 0.05, 0.12), outline);
	float alpha = mix(stealth_alpha * (0.76 + 0.22 * (1.0 - inner_glow)), 0.98, outline);
	ALBEDO = final_col;
	ALPHA = clamp(alpha, 0.18, 0.98);
}
