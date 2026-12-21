class_name ArtLibrary
extends RefCounted
# 矢量占位资产库：把「业务 id」映射到 docs/art/v2_ART_PACK.md 第 3 节约定的贴图
# 贴图缺失时返回 null，调用方可回退到 _draw 占位绘制

const COURTYARD: Texture2D = preload("res://assets/art/courtyard/courtyard_bg_1920x1080.png")

const HEN_ANIM_FRAMES: Dictionary = {
	"normal_hen": {
		"idle": [
			preload("res://assets/art/anim/hens/hen_normal_idle_0.png"),
			preload("res://assets/art/anim/hens/hen_normal_idle_1.png"),
		],
		"lay": [
			preload("res://assets/art/anim/hens/hen_normal_lay_0.png"),
			preload("res://assets/art/anim/hens/hen_normal_lay_1.png"),
		],
		"peck": [
			preload("res://assets/art/anim/hens/hen_normal_peck_0.png"),
			preload("res://assets/art/anim/hens/hen_normal_peck_1.png"),
			preload("res://assets/art/anim/hens/hen_normal_peck_2.png"),
		],
		"hurt": [
			preload("res://assets/art/anim/hens/hen_normal_hurt_0.png"),
		],
		# K4 补帧：开心 / 警觉 / 倒地（母鸡不做死亡移除，death 用于受击瘫软表现）
		"happy": [
			preload("res://assets/art/anim/hens/hen_normal_happy_0.png"),
			preload("res://assets/art/anim/hens/hen_normal_happy_1.png"),
			preload("res://assets/art/anim/hens/hen_normal_happy_2.png"),
		],
		"alert": [
			preload("res://assets/art/anim/hens/hen_normal_alert_0.png"),
			preload("res://assets/art/anim/hens/hen_normal_alert_1.png"),
		],
		"death": [
			preload("res://assets/art/anim/hens/hen_normal_death_0.png"),
		],
	},
	"fire_hen": {
		"idle": [
			preload("res://assets/art/anim/hens/hen_fire_idle_0.png"),
			preload("res://assets/art/anim/hens/hen_fire_idle_1.png"),
		],
		"lay": [
			preload("res://assets/art/anim/hens/hen_fire_lay_0.png"),
			preload("res://assets/art/anim/hens/hen_fire_lay_1.png"),
		],
		"peck": [
			preload("res://assets/art/anim/hens/hen_fire_peck_0.png"),
			preload("res://assets/art/anim/hens/hen_fire_peck_1.png"),
			preload("res://assets/art/anim/hens/hen_fire_peck_2.png"),
		],
		"hurt": [
			preload("res://assets/art/anim/hens/hen_fire_hurt_0.png"),
		],
		"happy": [
			preload("res://assets/art/anim/hens/hen_fire_happy_0.png"),
			preload("res://assets/art/anim/hens/hen_fire_happy_1.png"),
			preload("res://assets/art/anim/hens/hen_fire_happy_2.png"),
		],
		"alert": [
			preload("res://assets/art/anim/hens/hen_fire_alert_0.png"),
			preload("res://assets/art/anim/hens/hen_fire_alert_1.png"),
		],
		"death": [
			preload("res://assets/art/anim/hens/hen_fire_death_0.png"),
		],
	},
	"gold_hen": {
		"idle": [
			preload("res://assets/art/anim/hens/hen_gold_idle_0.png"),
			preload("res://assets/art/anim/hens/hen_gold_idle_1.png"),
		],
		"lay": [
			preload("res://assets/art/anim/hens/hen_gold_lay_0.png"),
			preload("res://assets/art/anim/hens/hen_gold_lay_1.png"),
		],
		"peck": [
			preload("res://assets/art/anim/hens/hen_gold_peck_0.png"),
			preload("res://assets/art/anim/hens/hen_gold_peck_1.png"),
			preload("res://assets/art/anim/hens/hen_gold_peck_2.png"),
		],
		"hurt": [
			preload("res://assets/art/anim/hens/hen_gold_hurt_0.png"),
		],
		"happy": [
			preload("res://assets/art/anim/hens/hen_gold_happy_0.png"),
			preload("res://assets/art/anim/hens/hen_gold_happy_1.png"),
			preload("res://assets/art/anim/hens/hen_gold_happy_2.png"),
		],
		"alert": [
			preload("res://assets/art/anim/hens/hen_gold_alert_0.png"),
			preload("res://assets/art/anim/hens/hen_gold_alert_1.png"),
		],
		"death": [
			preload("res://assets/art/anim/hens/hen_gold_death_0.png"),
		],
	},
}

const HERO_ANIM_FRAMES: Dictionary = {
	"knight": {
		"idle": [preload("res://assets/art/anim/heroes/hero_knight_idle_0.png")],
		"walk": [
			preload("res://assets/art/anim/heroes/hero_knight_walk_0.png"),
			preload("res://assets/art/anim/heroes/hero_knight_walk_1.png"),
			preload("res://assets/art/anim/heroes/hero_knight_walk_2.png"),
		],
		"attack": [
			preload("res://assets/art/anim/heroes/hero_knight_attack_0.png"),
			preload("res://assets/art/anim/heroes/hero_knight_attack_1.png"),
		],
		"hurt": [preload("res://assets/art/anim/heroes/hero_knight_hurt_0.png")],
		"death": [
			preload("res://assets/art/anim/heroes/hero_knight_death_0.png"),
			preload("res://assets/art/anim/heroes/hero_knight_death_1.png"),
		],
	},
	"archer": {
		"idle": [preload("res://assets/art/anim/heroes/hero_archer_idle_0.png")],
		"walk": [
			preload("res://assets/art/anim/heroes/hero_archer_walk_0.png"),
			preload("res://assets/art/anim/heroes/hero_archer_walk_1.png"),
			preload("res://assets/art/anim/heroes/hero_archer_walk_2.png"),
		],
		"attack": [
			preload("res://assets/art/anim/heroes/hero_archer_attack_0.png"),
			preload("res://assets/art/anim/heroes/hero_archer_attack_1.png"),
		],
		"hurt": [preload("res://assets/art/anim/heroes/hero_archer_hurt_0.png")],
		"death": [
			preload("res://assets/art/anim/heroes/hero_archer_death_0.png"),
			preload("res://assets/art/anim/heroes/hero_archer_death_1.png"),
		],
	},
	"mage": {
		"idle": [preload("res://assets/art/anim/heroes/hero_mage_idle_0.png")],
		"walk": [
			preload("res://assets/art/anim/heroes/hero_mage_walk_0.png"),
			preload("res://assets/art/anim/heroes/hero_mage_walk_1.png"),
			preload("res://assets/art/anim/heroes/hero_mage_walk_2.png"),
		],
		"attack": [
			preload("res://assets/art/anim/heroes/hero_mage_attack_0.png"),
			preload("res://assets/art/anim/heroes/hero_mage_attack_1.png"),
		],
		"hurt": [preload("res://assets/art/anim/heroes/hero_mage_hurt_0.png")],
		"death": [
			preload("res://assets/art/anim/heroes/hero_mage_death_0.png"),
			preload("res://assets/art/anim/heroes/hero_mage_death_1.png"),
		],
	},
}

const ENEMY_ANIM_FRAMES: Dictionary = {
	"skeleton": {
		"idle": [preload("res://assets/art/anim/enemies/enemy_skeleton_idle_0.png")],
		"walk": [
			preload("res://assets/art/anim/enemies/enemy_skeleton_walk_0.png"),
			preload("res://assets/art/anim/enemies/enemy_skeleton_walk_1.png"),
			preload("res://assets/art/anim/enemies/enemy_skeleton_walk_2.png"),
		],
		"attack": [
			preload("res://assets/art/anim/enemies/enemy_skeleton_attack_0.png"),
			preload("res://assets/art/anim/enemies/enemy_skeleton_attack_1.png"),
		],
		"hurt": [preload("res://assets/art/anim/enemies/enemy_skeleton_hurt_0.png")],
		"death": [
			preload("res://assets/art/anim/enemies/enemy_skeleton_death_0.png"),
			preload("res://assets/art/anim/enemies/enemy_skeleton_death_1.png"),
		],
	},
	"goblin": {
		"idle": [preload("res://assets/art/anim/enemies/enemy_goblin_idle_0.png")],
		"walk": [
			preload("res://assets/art/anim/enemies/enemy_goblin_walk_0.png"),
			preload("res://assets/art/anim/enemies/enemy_goblin_walk_1.png"),
			preload("res://assets/art/anim/enemies/enemy_goblin_walk_2.png"),
		],
		"attack": [
			preload("res://assets/art/anim/enemies/enemy_goblin_attack_0.png"),
			preload("res://assets/art/anim/enemies/enemy_goblin_attack_1.png"),
		],
		"hurt": [preload("res://assets/art/anim/enemies/enemy_goblin_hurt_0.png")],
		"death": [
			preload("res://assets/art/anim/enemies/enemy_goblin_death_0.png"),
			preload("res://assets/art/anim/enemies/enemy_goblin_death_1.png"),
		],
	},
	"runner": {
		"idle": [preload("res://assets/art/anim/enemies/enemy_runner_idle_0.png")],
		"walk": [
			preload("res://assets/art/anim/enemies/enemy_runner_walk_0.png"),
			preload("res://assets/art/anim/enemies/enemy_runner_walk_1.png"),
			preload("res://assets/art/anim/enemies/enemy_runner_walk_2.png"),
		],
		"attack": [
			preload("res://assets/art/anim/enemies/enemy_runner_attack_0.png"),
			preload("res://assets/art/anim/enemies/enemy_runner_attack_1.png"),
		],
		"hurt": [preload("res://assets/art/anim/enemies/enemy_runner_hurt_0.png")],
		"death": [
			preload("res://assets/art/anim/enemies/enemy_runner_death_0.png"),
			preload("res://assets/art/anim/enemies/enemy_runner_death_1.png"),
		],
	},
}

const BOSS_ANIM_FRAMES: Dictionary = {
	"idle": [preload("res://assets/art/anim/enemies/boss_goblin_king_idle_0.png")],
	"walk": [
		preload("res://assets/art/anim/enemies/boss_goblin_king_walk_0.png"),
		preload("res://assets/art/anim/enemies/boss_goblin_king_walk_1.png"),
	],
	"attack": [
		preload("res://assets/art/anim/enemies/boss_goblin_king_attack_0.png"),
		preload("res://assets/art/anim/enemies/boss_goblin_king_attack_1.png"),
	],
	"hurt": [preload("res://assets/art/anim/enemies/boss_goblin_king_hurt_0.png")],
	"roar": [preload("res://assets/art/anim/enemies/boss_goblin_king_roar_0.png")],
	"cast": [preload("res://assets/art/anim/enemies/boss_goblin_king_cast_0.png")],
	"death": [
		preload("res://assets/art/anim/enemies/boss_goblin_king_death_0.png"),
		preload("res://assets/art/anim/enemies/boss_goblin_king_death_1.png"),
		preload("res://assets/art/anim/enemies/boss_goblin_king_death_2.png"),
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

# K4：角色统一使用五阶材质（暗部 / 基础色 / 亮部 / 高光 / 边缘光）
const CHARACTER_SHADER: Shader = preload("res://assets/shaders/character_toon.gdshader")


static func make_character_material() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = CHARACTER_SHADER
	material.set_shader_parameter("flash_amount", 0.0)
	return material


# 死亡补帧：返回对应单位的完整 SpriteFrames，由调用方播放 "death"
static func death_frames(group: String, ident: String, tier: String = "normal") -> SpriteFrames:
	match group:
		"hero":
			return hero_frames(ident)
		"hen":
			return hen_frames(ident)
		_:
			return enemy_frames(ident, tier)


# 动画播放参数：loop 的动画写进 LOOPING，速度按角色类型分表
const LOOPING_ANIMS: Dictionary = {"idle": true, "walk": true}
const HEN_ANIM_SPEED: Dictionary = {
	"idle": 4.0, "lay": 7.0, "peck": 9.0, "hurt": 6.0,
	"happy": 7.0, "alert": 8.0, "death": 6.0,
}
const HERO_ANIM_SPEED: Dictionary = {
	"idle": 4.0, "walk": 8.0, "attack": 10.0, "hurt": 8.0, "death": 6.0,
}
const ENEMY_ANIM_SPEED: Dictionary = {
	"idle": 4.0, "walk": 7.0, "attack": 8.0, "hurt": 7.0, "roar": 5.0, "cast": 6.0,
	"death": 6.0,
}

# SpriteFrames 按角色 id 缓存，所有同类单位共享同一份动画资源
static var _frames_cache: Dictionary = {}


static func _build_sprite_frames(anims: Dictionary, speed_table: Dictionary) -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for anim_key in anims:
		var anim_name := String(anim_key)
		frames.add_animation(anim_name)
		frames.set_animation_loop(anim_name, bool(LOOPING_ANIMS.get(anim_name, false)))
		frames.set_animation_speed(anim_name, float(speed_table.get(anim_name, 6.0)))
		for texture in anims[anim_key]:
			frames.add_frame(anim_name, texture)
	return frames


# 按脚底 y 做轻微景深缩放：远端（y 小）略小，近端（y 大）略大
static func depth_scale(ground_y: float) -> float:
	return lerpf(0.90, 1.08, clampf((ground_y - 300.0) / 520.0, 0.0, 1.0))


static func hen_frames(hen_id: String) -> SpriteFrames:
	var key := "hen:%s" % hen_id
	if not _frames_cache.has(key):
		var anims: Dictionary = HEN_ANIM_FRAMES.get(hen_id, HEN_ANIM_FRAMES["normal_hen"])
		_frames_cache[key] = _build_sprite_frames(anims, HEN_ANIM_SPEED)
	return _frames_cache[key]


static func hero_frames(kind: String) -> SpriteFrames:
	var key := "hero:%s" % kind
	if not _frames_cache.has(key):
		var anims: Dictionary = HERO_ANIM_FRAMES.get(kind, HERO_ANIM_FRAMES["knight"])
		_frames_cache[key] = _build_sprite_frames(anims, HERO_ANIM_SPEED)
	return _frames_cache[key]


static func enemy_frames(kind: String, tier: String) -> SpriteFrames:
	var key := "boss" if tier == "boss" else "enemy:%s" % kind
	if not _frames_cache.has(key):
		var anims: Dictionary = BOSS_ANIM_FRAMES if tier == "boss" else ENEMY_ANIM_FRAMES.get(kind, ENEMY_ANIM_FRAMES["skeleton"])
		_frames_cache[key] = _build_sprite_frames(anims, ENEMY_ANIM_SPEED)
	return _frames_cache[key]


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
