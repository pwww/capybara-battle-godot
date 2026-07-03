extends Node
class_name AttackDirector
## 攻擊演出指揮 ── 出招/受擊雙方都有動態,期間鎖定計時(anim_lock)。
## 我方水豚(細節多):蹲身蓄力 →(大招原地旋轉)→ 換攻擊姿勢前撲揮擊 → 光彈 → 收勢回位
## 敵方(簡化):鼓起擠壓 → 前撲 → 光彈
## 受擊:閃紅 + 擠壓擊退回彈 + 碎光迸散;我方受擊換受擊姿勢,閃避時改播側移殘影

var bc: Control  # BattleController

func _init(controller: Control) -> void:
	bc = controller

func play(attacker_player: bool, big: bool, color: Color, on_impact: Callable) -> void:
	bc.anim_lock = true
	if attacker_player:
		await _player_attack(big, color, on_impact)
	else:
		await _enemy_attack(color, on_impact)
	if is_instance_valid(bc):
		bc.anim_lock = false

func _alive() -> bool:
	return is_instance_valid(bc) and bc.is_inside_tree()

# ── 我方出招 ──

func _player_attack(big: bool, color: Color, on_impact: Callable) -> void:
	var av: Control = bc.player_avatar
	var foe: Control = bc.enemy_avatar
	av.pivot_offset = av.size / 2.0
	var origin: Vector2 = av.position
	# 蓄力:蹲身壓低,大招再原地轉一圈發光
	var tw := bc.create_tween()
	tw.tween_property(av, "scale", Vector2(1.08, 0.86), 0.18) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(av, "position", origin + Vector2(-14, 10), 0.18)
	if big:
		tw.tween_property(av, "rotation_degrees", 360.0, 0.42) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		tw.parallel().tween_property(av, "modulate", color.lightened(0.35), 0.42)
	await bc.get_tree().create_timer(0.64 if big else 0.2).timeout
	if not _alive() or not is_instance_valid(av):
		return
	av.rotation_degrees = 0.0
	# 揮擊:換攻擊姿勢 + 朝敵方前撲
	bc.set_player_pose("attack")
	var lunge := bc.create_tween()
	lunge.set_parallel(true)
	lunge.tween_property(av, "position", origin + Vector2(46, -54), 0.12) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	lunge.tween_property(av, "scale", Vector2(1.16, 1.16), 0.12)
	lunge.tween_property(av, "rotation_degrees", 8.0, 0.12)
	await bc.get_tree().create_timer(0.14).timeout
	if not _alive():
		return
	await _projectile(av, foe, color, big)
	if not _alive():
		return
	on_impact.call()
	_hurt_react(foe, false, false)
	# 收勢回位
	if is_instance_valid(av):
		var back := bc.create_tween()
		back.set_parallel(true)
		back.tween_property(av, "position", origin, 0.2) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		back.tween_property(av, "scale", Vector2.ONE, 0.2)
		back.tween_property(av, "rotation_degrees", 0.0, 0.2)
		back.tween_property(av, "modulate", Color.WHITE, 0.2)
	await bc.get_tree().create_timer(0.5 if big else 0.4).timeout
	if _alive():
		bc.set_player_pose("back")

# ── 敵方出招(簡化)──

func _enemy_attack(color: Color, on_impact: Callable) -> void:
	var av: Control = bc.enemy_avatar
	var target: Control = bc.player_avatar
	av.pivot_offset = av.size / 2.0
	var origin: Vector2 = av.position
	var tw := bc.create_tween()
	tw.tween_property(av, "scale", Vector2(1.18, 0.84), 0.16)
	tw.tween_property(av, "position", origin + Vector2(-36, 40), 0.12) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(av, "scale", Vector2(0.94, 1.1), 0.12)
	await bc.get_tree().create_timer(0.3).timeout
	if not _alive() or not is_instance_valid(av):
		return
	var will_dodge: bool = bool(bc.dodge)   # 閃避在傷害內被消耗,先記下
	await _projectile(av, target, color, false)
	if not _alive():
		return
	on_impact.call()
	_hurt_react(target, true, will_dodge)
	if is_instance_valid(av):
		var back := bc.create_tween()
		back.set_parallel(true)
		back.tween_property(av, "position", origin, 0.2)
		back.tween_property(av, "scale", Vector2.ONE, 0.2)
	await bc.get_tree().create_timer(0.45).timeout

# ── 光彈 ──

func _projectile(from_av: Control, to_av: Control, color: Color, big: bool) -> void:
	var half := 26.0 if big else 14.0
	var p := ColorRect.new()
	p.color = color
	p.size = Vector2(half * 2, half * 2)
	p.rotation_degrees = 45.0
	bc.add_child(p)
	p.global_position = from_av.global_position + from_av.size / 2.0 - p.size / 2.0
	var target := to_av.global_position + to_av.size / 2.0 - p.size / 2.0
	var fly := bc.create_tween()
	fly.tween_property(p, "global_position", target, 0.38) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fly.parallel().tween_property(p, "rotation_degrees", 245.0, 0.38)
	await bc.get_tree().create_timer(0.4).timeout
	if is_instance_valid(p):
		p.queue_free()

# ── 受擊反應 ──

func _hurt_react(av: Control, is_player: bool, dodged: bool) -> void:
	if not is_instance_valid(av):
		return
	av.pivot_offset = av.size / 2.0
	var origin: Vector2 = av.position
	if is_player and dodged:
		# 瞬影閃避:快速側移殘影,不受擊
		av.modulate = Color(1, 1, 1, 0.45)
		var dz := bc.create_tween()
		dz.tween_property(av, "position", origin + Vector2(-70, 0), 0.09) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		dz.tween_property(av, "position", origin, 0.16) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		dz.parallel().tween_property(av, "modulate", Color.WHITE, 0.16)
		return
	if is_player:
		bc.set_player_pose("hurt")
	var knock := Vector2(-26, 16) if is_player else Vector2(20, -12)
	av.modulate = Color(1.0, 0.45, 0.45)
	var tw := bc.create_tween()
	tw.set_parallel(true)
	tw.tween_property(av, "position", origin + knock, 0.07)
	tw.tween_property(av, "scale", Vector2(0.88, 1.1), 0.07)
	tw.chain().tween_property(av, "position", origin, 0.16) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(av, "scale", Vector2.ONE, 0.16)
	tw.parallel().tween_property(av, "modulate", Color.WHITE, 0.24)
	_burst(av)
	if is_player:
		bc.get_tree().create_timer(0.5).timeout.connect(_restore_player_pose)

func _restore_player_pose() -> void:
	if is_instance_valid(bc):
		bc.set_player_pose("back")

## 命中碎光迸散(廉價粒子)
func _burst(av: Control) -> void:
	var center: Vector2 = av.global_position + av.size / 2.0
	for i in range(6):
		var p := ColorRect.new()
		p.color = Color(1.0, 0.85, 0.55)
		p.size = Vector2(10, 10)
		p.rotation_degrees = 45.0
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bc.add_child(p)
		p.global_position = center
		var ang := randf() * TAU
		var dist := 50.0 + randf() * 45.0
		var tw := bc.create_tween()
		tw.set_parallel(true)
		tw.tween_property(p, "global_position",
			center + Vector2.from_angle(ang) * dist, 0.32) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(p, "modulate", Color(1, 1, 1, 0), 0.32)
		tw.chain().tween_callback(p.queue_free)
