class_name ArtLibrary
extends RefCounted
# 矢量占位资产库：把「业务 id」映射到 ART_PACK.md 第 3 节约定的贴图
# 贴图缺失时返回 null，调用方可回退到 _draw 占位绘制

const COURTYARD: Texture2D = preload("res://assets/art/courtyard/courtyard_bg_1920x1080.png")

const HEN_FRAMES: Dictionary = {
	"normal_hen": [
		preload("res://assets/art/hens/hen_normal_a.png"),
		preload("res://assets/art/hens/hen_normal_b.png"),
	],
	"fire_hen": [
		preload("res://assets/art/hens/hen_fire_a.png"),
		preload("res://assets/art/hens/hen_fire_b.png"),
	],
	"gold_hen": [
		preload("res://assets/art/hens/hen_gold_a.png"),
		preload("res://assets/art/hens/hen_gold_b.png"),
	],
}

const EGG_TEXTURES: Dictionary = {
	"white": preload("res://assets/art/eggs/egg_white.png"),
	"gold": preload("res://assets/art/eggs/egg_gold.png"),
	"rainbow": preload("res://assets/art/eggs/egg_rainbow.png"),
	"giant": preload("res://assets/art/eggs/egg_giant.png"),
}

const CRACK_TEXTURES: Array[Texture2D] = [
	preload("res://assets/art/eggs/egg_crack_1.png"),
	preload("res://assets/art/eggs/egg_crack_2.png"),
	preload("res://assets/art/eggs/egg_crack_3.png"),
]

const HERO_TEXTURES: Dictionary = {
	"knight": preload("res://assets/art/heroes/hero_knight.png"),
	"archer": preload("res://assets/art/heroes/hero_archer.png"),
	"mage": preload("res://assets/art/heroes/hero_mage.png"),
}

const ENEMY_TEXTURES: Dictionary = {
	"skeleton": preload("res://assets/art/enemies/enemy_skeleton.png"),
	"goblin": preload("res://assets/art/enemies/enemy_goblin.png"),
	"runner": preload("res://assets/art/enemies/enemy_runner.png"),
}

const BOSS_TEXTURE: Texture2D = preload("res://assets/art/enemies/boss_bone_lord.png")

const DROP_TEXTURES: Dictionary = {
	"grain": preload("res://assets/art/drops/drop_grain.png"),
	"ember": preload("res://assets/art/drops/drop_ember.png"),
	"spark": preload("res://assets/art/drops/drop_spark.png"),
	"iron": preload("res://assets/art/drops/drop_iron.png"),
}

# 饲料按配方 id 命名：gold_corn / armor_feed / fire_feed / double_yolk / giant_egg / rage_pill
const FEED_TEXTURES: Dictionary = {
	"gold_corn": preload("res://assets/art/feeds/feed_gold_corn.png"),
	"armor_feed": preload("res://assets/art/feeds/feed_armor_feed.png"),
	"fire_feed": preload("res://assets/art/feeds/feed_fire_feed.png"),
	"double_yolk": preload("res://assets/art/feeds/feed_double_yolk.png"),
	"giant_egg": preload("res://assets/art/feeds/feed_giant_egg.png"),
	"rage_pill": preload("res://assets/art/feeds/feed_rage_pill.png"),
}

const TECH_TEXTURES: Dictionary = {
	"root_hen": preload("res://assets/art/tech/tech_root_hen.png"),
	"hammer_dmg_1": preload("res://assets/art/tech/tech_hammer_dmg_1.png"),
	"hammer_dmg_2": preload("res://assets/art/tech/tech_hammer_dmg_2.png"),
	"hammer_splash": preload("res://assets/art/tech/tech_hammer_splash.png"),
	"auto_hammer": preload("res://assets/art/tech/tech_auto_hammer.png"),
	"lucky_last_hit": preload("res://assets/art/tech/tech_lucky_last_hit.png"),
	"nest_speed": preload("res://assets/art/tech/tech_nest_speed.png"),
	"extra_nest": preload("res://assets/art/tech/tech_extra_nest.png"),
	"gold_hen": preload("res://assets/art/tech/tech_gold_hen.png"),
	"fire_hen": preload("res://assets/art/tech/tech_fire_hen.png"),
	"hourglass": preload("res://assets/art/tech/tech_hourglass.png"),
	"rage_lay": preload("res://assets/art/tech/tech_rage_lay.png"),
	"alchemy_pot": preload("res://assets/art/tech/tech_alchemy_pot.png"),
	"auto_craft": preload("res://assets/art/tech/tech_auto_craft.png"),
	"auto_magnet": preload("res://assets/art/tech/tech_auto_magnet.png"),
	"harvest_drop": preload("res://assets/art/tech/tech_harvest_drop.png"),
	"element_drops": preload("res://assets/art/tech/tech_element_drops.png"),
	"hero_training": preload("res://assets/art/tech/tech_hero_training.png"),
	"merge_3": preload("res://assets/art/tech/tech_merge_3.png"),
	"gold_plunder": preload("res://assets/art/tech/tech_gold_plunder.png"),
}

const FRAME_TEXTURES: Dictionary = {
	"locked": preload("res://assets/art/ui/frame_locked.png"),
	"available": preload("res://assets/art/ui/frame_available.png"),
	"maxed": preload("res://assets/art/ui/frame_maxed.png"),
}

const UI_ICONS: Dictionary = {
	"feather": preload("res://assets/art/ui/ui_icon_feather.png"),
	"clock": preload("res://assets/art/ui/ui_icon_clock.png"),
	"nest": preload("res://assets/art/ui/ui_icon_nest.png"),
	"hammer": preload("res://assets/art/ui/ui_icon_hammer.png"),
	"egg": preload("res://assets/art/ui/ui_icon_egg.png"),
	"lock": preload("res://assets/art/ui/ui_icon_lock.png"),
	"sound_on": preload("res://assets/art/ui/ui_icon_sound_on.png"),
	"sound_off": preload("res://assets/art/ui/ui_icon_sound_off.png"),
}

const PANEL_TEXTURE: Texture2D = preload("res://assets/art/ui/ui_panel_dark.png")


static func hen_frame(hen_id: String, frame: int) -> Texture2D:
	var frames: Array = HEN_FRAMES.get(hen_id, [])
	if frames.is_empty():
		return null
	return frames[clampi(frame, 0, frames.size() - 1)]


# 蛋形态映射：quality 0 白 / 1 金 / 2 彩虹；巨蛋专用体型
static func egg_texture(quality: int, giant: bool) -> Texture2D:
	if giant:
		return EGG_TEXTURES["giant"]
	match quality:
		1:
			return EGG_TEXTURES["gold"]
		2:
			return EGG_TEXTURES["rainbow"]
		_:
			return EGG_TEXTURES["white"]


static func crack_texture(stage: int) -> Texture2D:
	return CRACK_TEXTURES[clampi(stage - 1, 0, CRACK_TEXTURES.size() - 1)]


static func hero_texture(kind: String) -> Texture2D:
	return HERO_TEXTURES.get(kind, HERO_TEXTURES["knight"])


static func enemy_texture(kind: String, tier: String) -> Texture2D:
	if tier == "boss":
		return BOSS_TEXTURE
	return ENEMY_TEXTURES.get(kind, ENEMY_TEXTURES["skeleton"])


static func drop_texture(material_id: String) -> Texture2D:
	return DROP_TEXTURES.get(material_id, DROP_TEXTURES["grain"])


static func feed_texture(recipe_id: String) -> Texture2D:
	return FEED_TEXTURES.get(recipe_id, FEED_TEXTURES["gold_corn"])


static func tech_texture(node_id: String) -> Texture2D:
	return TECH_TEXTURES.get(node_id, TECH_TEXTURES["root_hen"])


static func frame_texture(state: String) -> Texture2D:
	if FRAME_TEXTURES.has(state):
		return FRAME_TEXTURES[state]
	return FRAME_TEXTURES["locked"]


static func icon(icon_id: String) -> Texture2D:
	return UI_ICONS.get(icon_id, UI_ICONS["egg"])


# 统一创建 TextureRect：美术包已按 1:1 输出，缩放交给调用方
static func texture_rect(texture: Texture2D, rect_size: Vector2) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = texture
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.size = rect_size
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr
