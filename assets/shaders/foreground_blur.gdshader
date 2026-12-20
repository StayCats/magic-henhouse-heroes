shader_type canvas_item;
render_mode unshaded;
// 预模糊前景：把庭院贴图底部一带做 9 tap 模糊 + 顶部渐隐，形成景深前景
// 只做画面处理，不新增资产文件

uniform float blur_px : hint_range(0.0, 12.0) = 5.0;
uniform float band_start : hint_range(0.0, 1.0) = 0.745;
uniform float strength : hint_range(0.0, 1.0) = 0.45;
uniform float tint_strength : hint_range(0.0, 1.0) = 0.18;

void fragment() {
	vec2 texel = TEXTURE_PIXEL_SIZE * blur_px;
	vec4 acc = texture(TEXTURE, UV) * 0.2;
	acc += texture(TEXTURE, UV + vec2(texel.x, 0.0)) * 0.12;
	acc += texture(TEXTURE, UV - vec2(texel.x, 0.0)) * 0.12;
	acc += texture(TEXTURE, UV + vec2(0.0, texel.y)) * 0.12;
	acc += texture(TEXTURE, UV - vec2(0.0, texel.y)) * 0.12;
	acc += texture(TEXTURE, UV + texel) * 0.08;
	acc += texture(TEXTURE, UV - texel) * 0.08;
	acc += texture(TEXTURE, UV + vec2(texel.x, -texel.y)) * 0.08;
	acc += texture(TEXTURE, UV + vec2(-texel.x, texel.y)) * 0.08;

	float fade = smoothstep(band_start, band_start + 0.09, UV.y) * strength;
	vec3 warm = mix(acc.rgb, vec3(1.0, 0.93, 0.78), tint_strength);
	COLOR = vec4(warm, acc.a * fade);
}
