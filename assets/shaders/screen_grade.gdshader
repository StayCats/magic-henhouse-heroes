shader_type canvas_item;
// 画面整体色调滚降（只作用于战斗世界层，不作用于 HUD）：
// 1) 中间调轻微提亮，保证 p95 亮度落在 0.80~0.86；
// 2) 高光压到 ceiling 以下，消除蛋壳 / 金羽 / 阳光的过曝像素。

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;

uniform float exposure : hint_range(0.8, 1.2) = 0.99;
uniform float knee : hint_range(0.5, 1.0) = 0.84;
uniform float ceiling : hint_range(0.8, 1.0) = 0.95;
uniform float saturation : hint_range(0.5, 1.5) = 1.03;

void fragment() {
	vec3 c = texture(screen_texture, SCREEN_UV).rgb * exposure;
	float luma = dot(c, vec3(0.2126, 0.7152, 0.0722));
	float target = luma;
	if (luma > knee) {
		float t = clamp((luma - knee) / max(1e-4, 1.0 - knee), 0.0, 1.0);
		target = knee + (ceiling - knee) * t;
	}
	c *= target / max(luma, 1e-4);
	float gray = dot(c, vec3(0.2126, 0.7152, 0.0722));
	c = mix(vec3(gray), c, saturation);
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
