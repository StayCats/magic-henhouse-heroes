class_name EntityPool
extends RefCounted
# 局内实体对象池：蛋 / 英雄 / 敌人 / 掉落物
#
# 池化节点常驻在共享容器下（World/Actors），回收时隐藏 + 关处理 +
# 碰撞层清零，因此既不参与绘制与帧更新，也不会被物理查询命中；再次取出只翻标志位，
# 不 instantiate、不 add_child、不 queue_free，稳态战斗里不再有实例化 / 释放抖动。

var scene: PackedScene
var container: Node

# 池内可复用节点
var _free: Array[Node] = []
# 本池创建过的全部节点：多个池共用一个容器（World/Actors）时，清场只回收自己的
var _owned: Array[Node] = []
# 累计真实实例化次数（只在池未命中时增加）
var created: int = 0
# 累计复用次数
var reused: int = 0


func _init(packed: PackedScene, host: Node, prewarm_count: int = 0) -> void:
	scene = packed
	container = host
	if prewarm_count > 0:
		prewarm(prewarm_count)


# 预热：一次性建好节点并直接放回池里，避免开战后第一批单位触发实例化
func prewarm(count: int) -> void:
	while _free.size() < count:
		release(_instantiate())


func _instantiate() -> Node:
	var node: Node = scene.instantiate()
	node.set_meta("pooled", true)
	container.add_child(node)
	_owned.append(node)
	created += 1
	return node


# 取出一个可复用节点（池空时才真实实例化）
func acquire() -> Node:
	var node: Node
	if _free.is_empty():
		node = _instantiate()
	else:
		node = _free.pop_back()
		reused += 1
	node.set_meta("pooled_free", false)
	if node.has_method("on_pool_acquire"):
		node.on_pool_acquire()
	return node


# 回收：节点仍在容器下，只是被停用，等待下次 acquire
# 用 pooled_free 标记保证幂等——局末批量清场后实体自己再回调一次也不会重复入池
func release(node: Node) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node.get_meta("pooled_free", false):
		return
	node.set_meta("pooled_free", true)
	if node.has_method("on_pool_release"):
		node.on_pool_release()
	elif node is CanvasItem:
		node.visible = false
		node.set_process(false)
	_free.append(node)


# 局末批量清场：只遍历本池创建过的节点，避免误伤共享容器里的其它池
func release_all() -> int:
	var count := 0
	for node in _owned:
		if is_instance_valid(node) and not node.get_meta("pooled_free", false):
			release(node)
			count += 1
	return count


func free_count() -> int:
	return _free.size()


func active_count() -> int:
	return _owned.size() - _free.size()
