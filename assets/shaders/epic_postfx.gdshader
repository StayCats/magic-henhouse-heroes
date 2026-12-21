shader_type canvas_item;
// K1 2D 后处理链：亮部提取 + 两趟高斯 + 暗角 + 颗粒
// 纯 canvas_item 实现，依赖 hint_screen_texture，GL Compatibility / Web 均可用

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform float bright_threshold : hint_range(0.0, 1.0) = 0.78;
uniform float bright_softness : hint_range(0.01, 0.5) = 0.16;
uniform float glow_strength : hint_range(0.0, 1.5) = 0.20;
uniform float blur_radius : hint_range(0.0, 12.0) = 5.0;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.22;
uniform float grain_strength : hint_range(0.0, 0.08) = 0.010;
uniform float highlight_knee : hint_range(0.5, 1.0) = 0.72;
uniform float highlight_shoulder : hint_range(0.0, 4.0) = 1.9;
uniform float warmth : hint_range(0.0, 0.3) = 0.055;

float luma(vec3 c) {
	return dot(c, vec3(0.2126, 0.7152, 0.0722));
}

// 亮部提取：只保留超过阈值的部分，并用软膝避免硬边
vec3 bright_pass(vec3 c) {
	float l = luma(c);
	float k = smoothstep(bright_threshold, bright_threshold + bright_softness, l);
	return c * k;
}

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 base = texture(screen_texture, uv).rgb;
	vec2 px = SCREEN_PIXEL_SIZE * blur_radius;

	// 第一趟：横向 5 tap 高斯（对亮部采样）
	vec3 h = vec3(0.0);
	h += bright_pass(texture(screen_texture, uv + vec2(-2.0 * px.x, 0.0)).rgb) * 0.06136;
	h += bright_pass(texture(screen_texture, uv + vec2(-1.0 * px.x, 0.0)).rgb) * 0.24477;
	h += bright_pass(texture(screen_texture, uv).rgb) * 0.38774;
	h += bright_pass(texture(screen_texture, uv + vec2(1.0 * px.x, 0.0)).rgb) * 0.24477;
	h += bright_pass(texture(screen_texture, uv + vec2(2.0 * px.x, 0.0)).rgb) * 0.06136;

	// 第二趟：纵向 5 tap 高斯
	vec3 v = vec3(0.0);
	v += bright_pass(texture(screen_texture, uv + vec2(0.0, -2.0 * px.y)).rgb) * 0.06136;
	v += bright_pass(texture(screen_texture, uv + vec2(0.0, -1.0 * px.y)).rgb) * 0.24477;
	v += bright_pass(texture(screen_texture, uv).rgb) * 0.38774;
	v += bright_pass(texture(screen_texture, uv + vec2(0.0, 1.0 * px.y)).rgb) * 0.24477;
	v += bright_pass(texture(screen_texture, uv + vec2(0.0, 2.0 * px.y)).rgb) * 0.06136;

	vec3 glow = (h + v) * 0.5;
	vec3 tint = vec3(1.0 + warmth, 1.0 + warmth * 0.45, 1.0 - warmth * 0.45);
	vec3 col = base + glow * glow_strength * tint;

	// 高光肩部：把接近纯白的部分压回可显示区间，控制过曝像素比例
	float m = max(max(col.r, col.g), col.b);
	if (m > highlight_knee) {
		float over = m - highlight_knee;
		float compressed = highlight_knee + over / (1.0 + over * highlight_shoulder);
		col *= compressed / max(m, 0.0001);
	}

	// 暗角：中心透明、四角压边，不压满全屏
	float vignette = smoothstep(0.82, 0.26, length(uv - 0.5) * 1.34);
	col *= mix(1.0, vignette, vignette_strength);

	// 颗粒：轻微胶片噪点，抵消加法辉光的色带
	float n = hash21(uv * vec2(1920.0, 1080.0) + vec2(TIME * 61.0, TIME * 37.0)) - 0.5;
	col += vec3(n) * grain_strength;

	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
