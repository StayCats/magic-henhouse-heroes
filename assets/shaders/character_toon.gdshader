shader_type canvas_item;
// 角色五阶材质：暗部 / 基础色 / 亮部 / 高光 / 边缘光
// 在原有贴图上做亮度分层（而不是整体提亮），并沿主光方向补一圈边缘光。
// 受击闪白仍然复用 flash_amount 参数，实体脚本无需改接口。

uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

// 1) 暗部：偏冷紫，压暗但不发黑
uniform vec3 shadow_tint : source_color = vec3(0.52, 0.47, 0.68);
uniform float shadow_strength : hint_range(0.0, 1.0) = 0.42;
// 2) 基础色：贴图原色，不动
// 3) 亮部：暖阳偏黄
uniform vec3 light_tint : source_color = vec3(1.06, 0.99, 0.86);
uniform float light_strength : hint_range(0.0, 1.0) = 0.30;
// 4) 高光：奶油金，只作用于最上层亮度
uniform vec3 highlight_tint : source_color = vec3(1.0, 0.95, 0.78);
uniform float highlight_strength : hint_range(0.0, 1.0) = 0.18;
// 5) 边缘光：右上方主光的轮廓光
uniform vec3 rim_color : source_color = vec3(0.98, 0.88, 0.64);
uniform float rim_strength : hint_range(0.0, 1.0) = 0.30;

// 主光方向（右上到左下），与 ArtLighting 的 keyDirection 对齐
uniform vec2 light_dir = vec2(0.55, -0.83);
// 分层阈值：暗部 / 亮部 / 高光
uniform float shadow_edge : hint_range(0.0, 1.0) = 0.36;
uniform float light_edge : hint_range(0.0, 1.0) = 0.62;
uniform float highlight_edge : hint_range(0.0, 1.0) = 0.90;

float band(float luma, float edge) {
	float width = 0.045;
	return smoothstep(edge - width, edge + width, luma);
}

void fragment() {
	// COLOR 只是 modulate，贴图必须显式采样，否则会退化成纯色剪影
	vec4 c = texture(TEXTURE, UV) * COLOR;
	float luma = dot(c.rgb, vec3(0.2126, 0.7152, 0.0722));

	vec3 shadow = mix(c.rgb, c.rgb * shadow_tint, shadow_strength);
	vec3 light = mix(c.rgb, c.rgb * light_tint, light_strength);
	vec3 high = mix(c.rgb, highlight_tint, highlight_strength);

	vec3 graded = mix(shadow, c.rgb, band(luma, shadow_edge));
	graded = mix(graded, light, band(luma, light_edge));
	graded = mix(graded, high, band(luma, highlight_edge));

	// 边缘光：朝主光方向采样 alpha，只在不透明像素内侧勾一条窄光边，避免描边发白膨胀
	vec2 texel = 1.0 / vec2(textureSize(TEXTURE, 0));
	float edge_alpha = texture(TEXTURE, UV + normalize(light_dir) * texel * 1.3).a;
	float rim = step(0.62, c.a) * (1.0 - smoothstep(0.25, 0.62, edge_alpha));
	graded = mix(graded, rim_color, rim * rim_strength);

	c.rgb = mix(graded, flash_color.rgb, flash_amount);
	COLOR = vec4(c.rgb, c.a);
}
