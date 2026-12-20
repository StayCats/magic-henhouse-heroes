shader_type canvas_item;
// 受击闪白：把自绘实体的颜色整体混向白色
// flash_amount 0 = 常态，1 = 纯白；实体脚本每帧写入该参数

uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

void fragment() {
	COLOR.rgb = mix(COLOR.rgb, flash_color.rgb, flash_amount);
}
