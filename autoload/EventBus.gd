extends Node
# 全局事件总线：局内战斗与 UI / 存档层解耦的唯一通道

# --- 单局流程 ---
signal battle_started
signal battle_ended(summary: Dictionary)
signal wave_changed(wave: int)

# --- 鸡舍 / 母鸡 ---
signal hen_fed(hen: Node, feed_name: String)
signal hen_satiety_changed(hen: Node)
signal egg_laid(egg: Node)
signal egg_hatched(spec: Dictionary)

# --- 砸蛋 ---
signal hammer_hit(egg: Node, damage: int)
signal hammer_splash_triggered(source: Node, position: Vector2, radius: float)

# --- 战斗单位 ---
signal hero_spawned(hero: Node)
signal hero_merged(hero: Node)
signal hero_died(hero: Node)
signal enemy_spawned(enemy: Node)
signal enemy_died(enemy: Node)
signal nest_damaged(hp: float, max_hp: float)
signal damage_number_requested(position: Vector2, amount: float, color: Color)

# --- 第 5 波 Boss ---
signal boss_warning_started(duration: float)
signal boss_spawned(enemy: Node)
signal boss_defeated

# --- 掉落 / 背包 / 合成 ---
signal loot_collected(material_id: String, amount: int)
signal inventory_changed
signal feed_crafted(feed: Dictionary)
signal feed_consumed(feed: Dictionary)

# --- 元进度 ---
signal currency_changed(amount: int)
signal tech_purchased(node_id: String, level: int)
signal meta_progress_reset

# --- 反馈层 ---
signal toast_requested(message: String)
signal screen_shake_requested(strength: float)
