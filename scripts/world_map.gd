extends Control
## WorldMap ── 第一區「村口・日常平原」(GAME_CONTEXT.md 3.2)
## 方案 A:單畫面手繪俯視底圖(map_plains.png)鋪滿世界,碰撞對齊畫面地形。
## 玩家四向走路動畫(3 幀踏步),不可走區域滑行碰撞;鏡頭固定(單畫面)。

signal encounter(monster: Dictionary)
signal open_deck
signal back_to_village
signal region_changed                  # D3:切換區域(main 重建地圖)

const RESPAWN_MS := 90 * 1000
const PLAYER_SPEED := 260.0
const WORLD_W := 720.0
const WORLD_H := 1280.0                # 世界座標(單張底圖)
const ZOOM := 1.5                      # 攝影機放大 → 可視區小於世界,捲動跟隨
const CTRL_H := 330.0                  # 底部搖桿操作區高度

## D3 區域定義(資料驅動;新增區域 = 加一筆)
const REGION_DEFS := {
	"village_plain": {
		"name": "村口・日常平原", "index": 0,
		"bg": "res://assets/bg/map_plains.png",
		"bounds": Rect2(120, 155, 470, 1010),
		"spawn": Vector2(360, 1110),
		"hint": "搖桿移動 ・ 北邊柵欄缺口:嘟嘟車站(Lv3)",
		"obstacles": [
			Rect2(0, 0, 325, 150),          # 北柵欄(左)── 缺口通車站
			Rect2(415, 0, 305, 150),        # 北柵欄(右)
			Rect2(0, 150, 140, 1010),       # 左:松林帶
			Rect2(510, 60, 210, 280),       # 右上:樹叢
			Rect2(520, 577, 174, 158),      # 右中:池塘
			Rect2(108, 493, 173, 242),      # 左中:岩石群
			Rect2(225, 1185, 280, 95),      # 南:柵門(景)
		],
		"exits": [
			{"rect": Rect2(325, 150, 90, 55), "to": "tuktuk_station",
				"lv": 3, "spawn": Vector2(360, 1160)},
		],
		"bushes": [
			Vector2(250, 800), Vector2(620, 900), Vector2(180, 1040),
			Vector2(300, 340), Vector2(660, 480),
		],
		"treasure": {"uid": "vp_treasure", "pos": Vector2(655, 1120)},
		"npc": {
			"uid": "npc_vp", "name": "阿嬤水豚", "pos": Vector2(185, 425),
			"sprite": "res://assets/characters/npc_grandma.png",
			"q": "在韓國,開動前要說哪句話?",
			"opts": ["잘 먹겠습니다(我要開動了)", "안녕하세요(你好)",
				"감사합니다(謝謝)", "안녕히 가세요(再見)"],
			"answer": 0, "reward": 3,
		},
		"monsters": [
			{
				"uid": "vp_slime", "name": "年糕史萊姆", "theme": "daily_life",
				"hp": 60.0, "fuse": 1.15, "atk": 0.9, "color": Color("efe0cf"), "speed": 60.0,
				"sprite": "res://assets/enemies/slime_tteok.png",
				"element": "土", "block": 0.05, "evade": 0.0, "tricks": ["fog"],
				"waypoints": [Vector2(420, 960), Vector2(300, 880)],
			},
			{
				"uid": "vp_soup", "name": "冷湯怪", "theme": "daily_life",
				"hp": 80.0, "fuse": 1.0, "atk": 1.0, "color": Color("7fb8c9"), "speed": 90.0,
				"sprite": "res://assets/enemies/cold_soup.png",
				"element": "水", "block": 0.10, "evade": 0.05, "tricks": ["fog", "shrink"],
				"waypoints": [Vector2(450, 650), Vector2(320, 560)],
			},
			{
				"uid": "vp_blanket", "name": "棉被妖", "theme": "daily_life",
				"hp": 100.0, "fuse": 0.9, "atk": 1.1, "color": Color("c9a7e8"), "speed": 120.0,
				"sprite": "res://assets/enemies/blanket_ghost.png",
				"element": "木", "block": 0.0, "evade": 0.15, "tricks": ["shake", "shrink"],
				"waypoints": [Vector2(300, 470), Vector2(470, 520), Vector2(370, 400)],
			},
		],
		"boss": {
			"uid": "vp_boss", "name": "年糕大王", "theme": "daily_life",
			"hp": 150.0, "fuse": 0.8, "atk": 1.25, "color": Color("f5d76e"), "speed": 75.0,
			"sprite": "res://assets/enemies/boss_tteok_king.png",
			"element": "土", "block": 0.20, "evade": 0.0, "tricks": ["chaos", "fog", "shake"],
			"boss": true, "region": "village_plain",
			"waypoints": [Vector2(330, 250), Vector2(440, 250), Vector2(385, 330)],
		},
	},
	"tuktuk_station": {
		"name": "嘟嘟車站", "index": 1,
		"bg": "res://assets/bg/map_station.png",
		"bounds": Rect2(60, 440, 600, 800),
		"spawn": Vector2(360, 1160),
		"hint": "月台有霧,小心迷途的旅字 ・ 南口:回村口平原",
		"obstacles": [
			Rect2(0, 0, 720, 430),          # 鐵軌+月台屋頂
			Rect2(0, 610, 300, 70),         # 月台邊緣(左)── 中央台階可下
			Rect2(455, 610, 265, 70),       # 月台邊緣(右)
			Rect2(50, 600, 170, 240),       # 售票亭
			Rect2(445, 745, 65, 80),        # 鐘塔
			Rect2(548, 620, 172, 130),      # 木箱(上)
			Rect2(545, 820, 135, 125),      # 木箱(下)
			Rect2(0, 963, 268, 80),         # 柵欄(左)── 中央閘門可通
			Rect2(437, 963, 283, 80),       # 柵欄(右)
			Rect2(0, 640, 48, 323),         # 廣場左界
			Rect2(688, 640, 32, 323),       # 廣場右界
			Rect2(0, 1043, 270, 237),       # 南徑左
			Rect2(438, 1043, 282, 237),     # 南徑右
		],
		"exits": [
			{"rect": Rect2(280, 1225, 150, 55), "to": "village_plain",
				"lv": 1, "spawn": Vector2(368, 210)},
		],
		"bushes": [Vector2(250, 935), Vector2(105, 905)],
		"treasure": {"uid": "ts_treasure", "pos": Vector2(615, 790)},
		"npc": {
			"uid": "npc_ts", "name": "站長水豚", "pos": Vector2(378, 645),
			"sprite": "res://assets/characters/npc_stationmaster.png",
			"q": "「기차」是哪一種交通工具?",
			"opts": ["火車", "公車", "計程車", "飛機"],
			"answer": 0, "reward": 3,
		},
		"monsters": [
			{
				"uid": "ts_tuktuk", "name": "迷途嘟嘟車", "theme": "movement_place",
				"hp": 90.0, "fuse": 0.95, "atk": 1.05, "color": Color("6fb8b0"), "speed": 100.0,
				"sprite": "res://assets/enemies/lost_tuktuk.png",
				"element": "金", "block": 0.15, "evade": 0.05, "tricks": ["shake", "chaos"],
				"waypoints": [Vector2(180, 520), Vector2(540, 520)],
			},
			{
				"uid": "ts_ghost", "name": "時刻表幽靈", "theme": "movement_place",
				"hp": 110.0, "fuse": 0.9, "atk": 1.1, "color": Color("d9d3c0"), "speed": 130.0,
				"sprite": "res://assets/enemies/timetable_ghost.png",
				"element": "木", "block": 0.0, "evade": 0.18, "tricks": ["fog", "shrink"],
				"waypoints": [Vector2(140, 900), Vector2(420, 710), Vector2(600, 890)],
			},
		],
		"boss": {
			"uid": "ts_boss", "name": "行李箱大王", "theme": "movement_place",
			"hp": 200.0, "fuse": 0.75, "atk": 1.3, "color": Color("a9793f"), "speed": 70.0,
			"sprite": "res://assets/enemies/boss_luggage_king.png",
			"element": "土", "block": 0.25, "evade": 0.0, "tricks": ["chaos", "shake", "fog"],
			"boss": true, "region": "tuktuk_station",
			"waypoints": [Vector2(300, 760), Vector2(430, 760)],
		},
	},
}

static var current_region := "village_plain"   # 跨畫面保留目前區域
static var defeated: Dictionary = {}   # uid -> 擊倒時刻 msec(跨畫面保留)
static var resume_pos := Vector2.ZERO  # 戰鬥結束後回到開戰位置
static var resume_valid := false

var _rd: Dictionary = {}               # 目前區域定義
var _world: Control                    # 世界容器(縮放+攝影機跟隨)
var _view: Control                     # 可視視窗(裁切)
var _stick: VirtualJoystick            # 底部虛擬搖桿
var _bushes: Array = []                # D2 草叢
var _treasure: Control = null          # D4 秘寶
var _npc: Control = null               # D4 支線謎題 NPC
var _player: Area2D
var _monsters: Array[Area2D] = []
var _boss: Area2D
var _boss_out := false
var _grace := 1.2
var _locked := false
var _respawn_tick := 0.0

static func mark_defeated(uid: String) -> void:
	defeated[uid] = Time.get_ticks_msec()

func _ready() -> void:
	_rd = REGION_DEFS[current_region]
	# 可視視窗(上方,裁切世界)+ 底部操作區
	_view = Control.new()
	_view.clip_contents = true
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.offset_bottom = -CTRL_H
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_view)
	_world = Control.new()
	_world.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world.scale = Vector2(ZOOM, ZOOM)
	_view.add_child(_world)
	_build_background()                 # 世界底圖(掛在 _world 內)
	_player = MapPlayer.new()
	_player.position = _rd["spawn"]
	if resume_valid:
		_player.position = resume_pos
		resume_valid = false
	for m in _rd["monsters"]:
		var node := WanderMonster.new(m)
		node.area_entered.connect(_on_monster_touch.bind(node))
		_world.add_child(node)
		_monsters.append(node)
	_boss = WanderMonster.new(_rd["boss"])
	_boss.area_entered.connect(_on_monster_touch.bind(_boss))
	_world.add_child(_boss)
	for bp in _rd["bushes"]:
		var bush := BushNode.new()
		bush.position = bp
		_world.add_child(bush)
		_bushes.append(bush)
	# D4 秘寶:發光單字卡(每區一枚,撿過永久消失)
	if _rd.has("treasure") \
			and not GameState.treasures_found.has(String(_rd["treasure"]["uid"])):
		_treasure = TreasureNode.new()
		_treasure.position = _rd["treasure"]["pos"]
		_world.add_child(_treasure)
	# D4 支線謎題 NPC
	if _rd.has("npc"):
		_npc = NpcNode.new(String(_rd["npc"]["name"]), String(_rd["npc"].get("sprite", "")))
		_npc.position = _rd["npc"]["pos"]
		_world.add_child(_npc)
	_world.add_child(_player)
	_build_overlay()
	_refresh_monsters()

# ── 背景(固定世界尺寸,掛在 _world 內隨攝影機移動)──

func _build_background() -> void:
	var bg_path := String(_rd["bg"])
	if ResourceLoader.exists(bg_path):
		var bg := TextureRect.new()
		bg.texture = load(bg_path)
		bg.position = Vector2.ZERO
		bg.size = Vector2(WORLD_W, WORLD_H)
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_world.add_child(bg)
	else:
		var ground := ColorRect.new()
		ground.color = Color("6f8f4a")
		ground.position = Vector2.ZERO
		ground.size = Vector2(WORLD_W, WORLD_H)
		ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_world.add_child(ground)

# ── 固定 UI(覆蓋層,錨點排版)──

func _build_overlay() -> void:
	# 底部操作區(深色分區 + 虛擬搖桿;先加,讓其餘按鈕疊在上層)
	var zone := PanelContainer.new()
	var zbg := StyleBoxFlat.new()
	zbg.bg_color = Color("1c1830")
	zbg.border_color = Color("4a3b2a")
	zbg.border_width_top = 4
	zone.add_theme_stylebox_override("panel", zbg)
	zone.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	zone.offset_top = -CTRL_H
	add_child(zone)
	_stick = VirtualJoystick.new()
	zone.add_child(_stick)

	# 標題列(頂部置中)
	var title_bar := PanelContainer.new()
	title_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	title_bar.offset_left = 180
	title_bar.offset_right = -180
	title_bar.offset_top = 14
	title_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title := Label.new()
	title.text = String(_rd["name"])
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color("ffe6b8"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_bar.add_child(title)
	add_child(title_bar)

	# 回村(左上)
	var back := Button.new()
	back.text = "◀ 回村"
	back.add_theme_font_size_override("font_size", 24)
	back.set_anchors_preset(Control.PRESET_TOP_LEFT)
	back.offset_left = 16
	back.offset_top = 14
	back.offset_right = 16 + 150
	back.offset_bottom = 14 + 60
	back.pressed.connect(func() -> void: back_to_village.emit())
	add_child(back)

	# 卡組(回村鈕旁):地圖上直接調整出戰卡組
	var deck_btn := Button.new()
	deck_btn.text = "卡組"
	deck_btn.icon = UiIcons.tex("card")
	deck_btn.add_theme_constant_override("icon_max_width", 24)
	deck_btn.add_theme_font_size_override("font_size", 22)
	deck_btn.anchor_left = 1.0
	deck_btn.anchor_right = 1.0
	deck_btn.anchor_top = 1.0
	deck_btn.anchor_bottom = 1.0
	deck_btn.offset_left = -146
	deck_btn.offset_right = -16
	deck_btn.offset_top = -66 - 60
	deck_btn.offset_bottom = -66
	UiIcons.paper_button(deck_btn)
	deck_btn.pressed.connect(func() -> void:
		resume_pos = _player.position   # 回來時原地續走
		resume_valid = true
		open_deck.emit())
	add_child(deck_btn)

	# 等級(右上,右對齊)
	var lv := Label.new()
	lv.text = "Lv %d" % GameState.level
	lv.add_theme_font_size_override("font_size", 26)
	lv.add_theme_color_override("font_color", Color("ffb85c"))
	lv.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	lv.offset_left = -180
	lv.offset_right = -18
	lv.offset_top = 22
	lv.offset_bottom = 58
	lv.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(lv)

	# 操作提示(貼在可視區底邊、操作區上方)
	var hint_bar := PanelContainer.new()
	hint_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hint_bar.offset_left = 12
	hint_bar.offset_right = -12
	hint_bar.offset_top = -CTRL_H - 48
	hint_bar.offset_bottom = -CTRL_H - 4
	hint_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hint := Label.new()
	hint.text = String(_rd["hint"])
	hint.add_theme_font_size_override("font_size", 18)
	hint.add_theme_color_override("font_color", Color("e6dcff"))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_bar.add_child(hint)
	add_child(hint_bar)

# ── 輸入與移動 ──

func _process(delta: float) -> void:
	if _locked:
		return
	if _grace > 0.0:
		_grace -= delta
	var dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if dir == Vector2.ZERO and _stick != null:
		dir = _stick.dir()
	var moved := false
	if dir.length() > 0.05:
		var p: Vector2 = _player.position + dir * PLAYER_SPEED * delta
		var bounds: Rect2 = _rd["bounds"]
		p.x = clampf(p.x, bounds.position.x, bounds.end.x)
		p.y = clampf(p.y, bounds.position.y, bounds.end.y)
		if not _blocked(p):
			_player.position = p
			moved = true
		elif not _blocked(Vector2(p.x, _player.position.y)):
			_player.position.x = p.x
			moved = true
		elif not _blocked(Vector2(_player.position.x, p.y)):
			_player.position.y = p.y
			moved = true
	(_player as MapPlayer).set_motion(dir if moved else Vector2.ZERO, delta)
	# D3:區域出口偵測
	for e in _rd["exits"]:
		if (e["rect"] as Rect2).has_point(_player.position):
			if GameState.level >= int(e["lv"]):
				current_region = String(e["to"])
				resume_pos = e["spawn"]
				resume_valid = true
				_locked = true
				region_changed.emit()
				return
			elif _grace <= 0.0:
				_float_map_text(_player.position, "Lv%d 解鎖" % int(e["lv"]), Color("ff9a9a"))
				_grace = 1.5
	# D1:餵玩家位置給活著的怪(感應圈追擊)
	for node in _monsters:
		if (node as WanderMonster).active:
			(node as WanderMonster).sense_player(_player.position)
	if _boss and (_boss as WanderMonster).active:
		(_boss as WanderMonster).sense_player(_player.position)
	_check_bushes()
	_check_treasure()
	_check_npc()
	_update_camera()
	_check_respawn(delta)

## D4 支線謎題:走近 NPC 開對話(答對給橘子,一次性)
func _check_npc() -> void:
	if _npc == null or _locked or _grace > 0.0:
		return
	if _player.position.distance_to(_npc.position) > 56.0:
		return
	var nd: Dictionary = _rd["npc"]
	if GameState.treasures_found.has(String(nd["uid"])):
		_float_map_text(_npc.position, "謝謝你,旅人!", Color("d8d8e8"))
		_grace = 2.0
		return
	_locked = true
	_show_riddle_popup(nd)

func _show_riddle_popup(nd: Dictionary) -> void:
	var popup := Control.new()
	popup.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(popup)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.07, 0.66)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	popup.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	popup.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(620, 0)
	UiIcons.board_panel(panel)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var title := Label.new()
	title.text = "%s 的謎題" % String(nd["name"])
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", UiIcons.ORANGE)
	box.add_child(title)
	var q := Label.new()
	q.text = String(nd["q"])
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	q.add_theme_font_size_override("font_size", 22)
	q.add_theme_color_override("font_color", UiIcons.INK)
	q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(q)
	var opts: Array = nd["opts"]
	for i in range(opts.size()):
		var b := Button.new()
		b.text = String(opts[i])
		b.custom_minimum_size = Vector2(0, 60)
		b.add_theme_font_size_override("font_size", 20)
		UiIcons.paper_button(b)
		var idx := i
		b.pressed.connect(func() -> void:
			popup.queue_free()
			_locked = false
			_grace = 2.0
			if idx == int(nd["answer"]):
				GameState.treasures_found[String(nd["uid"])] = true
				GameState.orange_balance += int(nd["reward"])
				GameState.save()
				AudioManager.play_sfx("victory")
				_float_map_text(_npc.position,
					"答對了!+%d 橘子" % int(nd["reward"]), Color("ffb85c"))
			else:
				AudioManager.play_sfx("wrong")
				_float_map_text(_npc.position, "再想想看⋯", Color("ff9a9a")))
		box.add_child(b)
	var leave := Button.new()
	leave.text = "下次再說"
	leave.custom_minimum_size = Vector2(0, 52)
	leave.add_theme_font_size_override("font_size", 18)
	UiIcons.paper_button(leave)
	leave.pressed.connect(func() -> void:
		popup.queue_free()
		_locked = false
		_grace = 2.0)
	box.add_child(leave)

## D4 秘寶拾取:隨機一張低星卡直接 +2 星(探索獎勵)
func _check_treasure() -> void:
	if _treasure == null or not is_instance_valid(_treasure):
		return
	if _player.position.distance_to(_treasure.position) > 46.0:
		return
	GameState.treasures_found[String(_rd["treasure"]["uid"])] = true
	var pool: Array = VocabDB.cards.filter(func(c) -> bool:
		return GameState.star_of(String(c["id"])) < 4)
	if pool.is_empty():
		pool = VocabDB.cards
	var card: Dictionary = pool[randi() % pool.size()]
	GameState.add_star(String(card["id"]), 2)
	GameState.save()
	AudioManager.play_sfx("victory")
	_float_map_text(_treasure.position, "秘寶!「%s」+2★" % String(card["w"]), Color("9fe8ff"))
	var t := create_tween()
	t.tween_property(_treasure, "modulate", Color(1, 1, 1, 0), 0.5)
	t.tween_callback(_treasure.queue_free)
	_treasure = null

## 攝影機:跟隨玩家、貼齊世界邊緣;世界小於視窗的軸置中
func _update_camera() -> void:
	var vs := _view.size
	var wp := Vector2(WORLD_W, WORLD_H) * ZOOM
	var target := vs * 0.5 - _player.position * ZOOM
	var px := (vs.x - wp.x) * 0.5 if wp.x <= vs.x else clampf(target.x, vs.x - wp.x, 0.0)
	var py := (vs.y - wp.y) * 0.5 if wp.y <= vs.y else clampf(target.y, vs.y - wp.y, 0.0)
	_world.position = Vector2(px, py)

## D2 草叢拾取:走近未採收的草叢自動採
func _check_bushes() -> void:
	for b in _bushes:
		var bush := b as BushNode
		if not bush.has_berries:
			continue
		if _player.position.distance_to(bush.position) > 46.0:
			continue
		bush.harvest()
		AudioManager.play_sfx("flip")
		# 稀有:泡菜炸彈(限帶 1)
		if GameState.item_count("kimchi_bomb") == 0 and randf() < 0.10:
			GameState.add_item("kimchi_bomb")
			_float_map_text(bush.position, "泡菜炸彈!", Color("ff8a5c"))
			continue
		var got := GameState.pick_orange(1 + (1 if randf() < 0.35 else 0))
		if got > 0:
			_float_map_text(bush.position, "+%d 橘子" % got, Color("ffb85c"))
		else:
			_float_map_text(bush.position, "今日採集額滿", Color("9d93b8"))

func _float_map_text(world_pos: Vector2, text: String, col: Color) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 26)
	l.add_theme_color_override("font_color", col)
	l.position = world_pos + Vector2(-60, -70)
	l.size = Vector2(140, 30)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_world.add_child(l)
	var t := create_tween()
	t.set_parallel(true)
	t.tween_property(l, "position", l.position + Vector2(0, -46), 1.0)
	t.tween_property(l, "modulate", Color(1, 1, 1, 0), 1.0)
	t.chain().tween_callback(l.queue_free)

func _blocked(p: Vector2) -> bool:
	for r in _rd["obstacles"]:
		if (r as Rect2).has_point(p):
			return true
	return false

# ── 遭遇 / 區域縮放 / 重生 ──

func _on_monster_touch(area: Area2D, node: Area2D) -> void:
	if area != _player or _locked or _grace > 0.0:
		return
	_locked = true
	resume_pos = _player.position
	resume_valid = true
	_show_encounter_popup(_scaled((node as WanderMonster).data))

# ── 戰前彈窗:怪物情報 + 選擇出戰水豚 + 開戰/逃跑 ──

var _popup: Control = null
var _sel_job := ""
var _job_btns: Dictionary = {}
var _down_jobs: Dictionary = {}    # C2:昏倒中職業
var _pending_m: Dictionary = {}    # 本次遭遇的怪物資料

func _show_encounter_popup(m: Dictionary) -> void:
	_pending_m = m
	_down_jobs.clear()
	_sel_job = String(GameState.current_class()["id"])
	if GameState.is_fainted(_sel_job):
		_sel_job = ""
		for c in GameState.CLASSES:
			var jid0 := String(c["id"])
			if GameState.job_unlocked(jid0) and not GameState.is_fainted(jid0):
				_sel_job = jid0
				break
	_popup = Control.new()
	_popup.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_popup)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.07, 0.66)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_popup.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_popup.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(620, 0)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)

	var title := Label.new()
	title.text = "遺忘怪出現!"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color("ff9a9a"))
	box.add_child(title)

	# 怪物情報列
	var mrow := HBoxContainer.new()
	mrow.alignment = BoxContainer.ALIGNMENT_CENTER
	mrow.add_theme_constant_override("separation", 14)
	var mtex := TextureRect.new()
	mtex.custom_minimum_size = Vector2(110, 110)
	mtex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mtex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var sp := String(m.get("sprite", ""))
	if ResourceLoader.exists(sp):
		mtex.texture = load(sp)
	mrow.add_child(mtex)
	var minfo := Label.new()
	var elem := String(m.get("element", ""))
	var info_text := "%s%s\nHP %d" % [
		String(m.get("name", "???")),
		("【%s】" % elem) if not elem.is_empty() else "",
		int(m.get("hp", 0))]
	if not elem.is_empty():
		for c in GameState.CLASSES:
			if String(GameState.ELEMENT_COUNTERS.get(String(c["element"]), "")) == elem:
				info_text += "\n剋星:%s(%s剋%s)" % [String(c["name"]), String(c["element"]), elem]
				break
	minfo.text = info_text
	minfo.add_theme_font_size_override("font_size", 24)
	mrow.add_child(minfo)
	box.add_child(mrow)

	var pick := Label.new()
	pick.text = "選擇出戰水豚"
	pick.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pick.add_theme_font_size_override("font_size", 20)
	pick.add_theme_color_override("font_color", Color("9fe8ff"))
	box.add_child(pick)

	# 六職業列(未解鎖 = 暗+鎖;主軸職業永遠可選)
	var jrow := HBoxContainer.new()
	jrow.alignment = BoxContainer.ALIGNMENT_CENTER
	jrow.add_theme_constant_override("separation", 8)
	_job_btns.clear()
	var stage := maxi(GameState.evo_stage(), 0)
	for c in GameState.CLASSES:
		var jid := String(c["id"])
		var unlocked := GameState.job_unlocked(jid)
		var down := GameState.is_fainted(jid)
		var b := Button.new()
		b.custom_minimum_size = Vector2(88, 88)
		b.expand_icon = true
		b.disabled = not unlocked
		var icon_path := GameState.capy_sprite(jid, stage)
		if ResourceLoader.exists(icon_path):
			b.icon = load(icon_path)
		if not unlocked:
			b.tooltip_text = "%s尚未解鎖:%s ≥%d 分" % [
				String(c["name"]), String(GameState.AXIS_NAME[c["axis"]]),
				int(GameState.JOB_UNLOCK_SCORE)]
		elif down:
			# C2 昏倒中:點擊 = 花 5 顆橘子喚醒
			var rem := GameState.faint_remaining(jid)
			b.tooltip_text = "%s昏倒中(%d:%02d)・點擊花 %d 顆橘子喚醒" % [
				String(c["name"]), rem / 60, rem % 60, GameState.WAKE_COST]
			b.pressed.connect(func() -> void:
				if GameState.wake_job(jid):
					AudioManager.play_sfx("victory")
					var mm: Dictionary = _pending_m
					_popup.queue_free()
					_show_encounter_popup(mm)   # 重建彈窗刷新狀態
				else:
					AudioManager.play_sfx("wrong"))
		else:
			b.tooltip_text = String(c["name"])
			b.pressed.connect(func() -> void:
				AudioManager.play_sfx("flip")
				_sel_job = jid
				_update_job_highlight())
		jrow.add_child(b)
		_job_btns[jid] = b
		if down:
			_down_jobs[jid] = true
	box.add_child(jrow)

	# 開戰 / 逃跑
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 12)
	var flee := Button.new()
	flee.text = "逃跑"
	flee.custom_minimum_size = Vector2(0, 72)
	flee.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flee.add_theme_font_size_override("font_size", 26)
	flee.pressed.connect(_on_flee)
	brow.add_child(flee)
	var fight := Button.new()
	fight.text = "開戰!"
	fight.custom_minimum_size = Vector2(0, 72)
	fight.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fight.size_flags_stretch_ratio = 1.6
	fight.add_theme_font_size_override("font_size", 26)
	fight.add_theme_color_override("font_color", Color("ffb85c"))
	fight.pressed.connect(func() -> void: _on_fight(m))
	brow.add_child(fight)
	box.add_child(brow)
	_update_job_highlight()

func _update_job_highlight() -> void:
	for jid in _job_btns:
		var b: Button = _job_btns[jid]
		if b.disabled:
			b.modulate = Color(0.30, 0.28, 0.38, 1.0)
		elif _down_jobs.has(jid):
			b.modulate = Color(0.35, 0.33, 0.50, 1.0)   # 昏倒:暗藍灰
		else:
			b.modulate = Color.WHITE if String(jid) == _sel_job else Color(0.55, 0.52, 0.66, 1.0)

func _on_fight(m: Dictionary) -> void:
	if _sel_job.is_empty() or GameState.is_fainted(_sel_job):
		AudioManager.play_sfx("wrong")
		return   # 全員昏倒/選中昏倒者 → 不能開戰(去喚醒或逃跑)
	GameState.chosen_job = _sel_job
	GameState.selected_class = GameState.current_class()
	GameState.save()
	_popup.queue_free()
	_popup = null
	encounter.emit(m)

## C4 逃跑機率:一般 70%,魔王 40%;失敗強制開戰
func _on_flee() -> void:
	var odds := 0.4 if bool(_pending_m.get("boss", false)) else 0.7
	if randf() < odds:
		AudioManager.play_sfx("flip")
		_popup.queue_free()
		_popup = null
		_locked = false
		_grace = 1.5   # 短暫無敵,避免原地再觸發
		return
	AudioManager.play_sfx("wrong")
	if _sel_job.is_empty():
		# 全員昏倒又逃跑失敗:仁慈處理,放你走
		_popup.queue_free()
		_popup = null
		_locked = false
		_grace = 1.5
		return
	_on_fight(_pending_m)   # 被霧纏住,強制開戰

## 區域難度縮放:HP/攻擊 ×1.03^區序,引信 ÷1.03^區序
func _scaled(m: Dictionary) -> Dictionary:
	var s := pow(1.03, int(_rd["index"]))
	var d := m.duplicate()
	d["hp"] = float(m["hp"]) * s
	d["atk"] = float(m.get("atk", 1.0)) * s
	d["fuse"] = float(m.get("fuse", 1.0)) / s
	return d

func _refresh_monsters() -> void:
	var boss_done: bool = GameState.bosses_defeated.has(current_region)
	var now := Time.get_ticks_msec()
	var all_dead := true
	for node in _monsters:
		var uid := String((node as WanderMonster).data["uid"])
		# 頭目在場時小兵不重生
		var dead: bool = defeated.has(uid) \
			and (now - int(defeated[uid]) < RESPAWN_MS or (_boss_out and not boss_done))
		if not dead:
			defeated.erase(uid)
			all_dead = false
		_set_active(node, not dead)
	if all_dead and not boss_done:
		_boss_out = true
	_set_active(_boss, _boss_out and not boss_done)

func _set_active(node: Area2D, alive: bool) -> void:
	node.visible = alive
	node.set_deferred("monitoring", alive)
	node.set_deferred("monitorable", alive)
	(node as WanderMonster).active = alive

func _check_respawn(delta: float) -> void:
	_respawn_tick += delta
	if _respawn_tick >= 1.0:
		_respawn_tick = 0.0
		_refresh_monsters()

# ─────────────────────────── 內部節點 ───────────────────────────

## 虛擬搖桿:鋪滿底部操作區,基座固定在區域中心,拇指拖曳出方向
class VirtualJoystick extends Control:
	const RADIUS := 100.0
	const KNOB := 42.0

	var _active := false
	var _vec := Vector2.ZERO

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func dir() -> Vector2:
		return _vec

	func _center() -> Vector2:
		return size * 0.5

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventScreenTouch:
			_active = e.pressed
			if e.pressed:
				_update_vec(e.position)
			else:
				_vec = Vector2.ZERO
			queue_redraw()
		elif e is InputEventScreenDrag and _active:
			_update_vec(e.position)
			queue_redraw()

	func _update_vec(p: Vector2) -> void:
		_vec = ((p - _center()) / RADIUS).limit_length(1.0)

	func _draw() -> void:
		var c := _center()
		# 外暈 + 基座 + 邊圈
		draw_circle(c, RADIUS + 10, Color(0.90, 0.92, 1.00, 0.06))
		draw_circle(c, RADIUS, Color(0.14, 0.12, 0.24, 0.92))
		draw_arc(c, RADIUS, 0.0, TAU, 48, Color(0.55, 0.52, 0.75, 0.85), 3.0)
		# 十字方向刻度
		for a in [0.0, PI * 0.5, PI, PI * 1.5]:
			var t := c + Vector2(cos(a), sin(a)) * (RADIUS - 14.0)
			draw_circle(t, 4.0, Color(0.55, 0.52, 0.75, 0.6))
		# 蘑菇頭(隨輸入偏移)
		var knob := c + _vec * (RADIUS - KNOB * 0.5)
		draw_circle(knob, KNOB, Color(0.88, 0.85, 0.97, 0.95))
		draw_circle(knob, KNOB - 9.0, Color(0.56, 0.51, 0.74, 1.0))

## D2 草叢(像素素材版;缺圖時退回程式繪製)
class BushNode extends Control:
	const TEX_FULL := "res://assets/props/bush_full.png"
	const TEX_EMPTY := "res://assets/props/bush_empty.png"

	var has_berries := true
	var _spr: Sprite2D = null

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		if ResourceLoader.exists(TEX_FULL) and ResourceLoader.exists(TEX_EMPTY):
			_spr = Sprite2D.new()
			_spr.texture = load(TEX_FULL)
			_spr.scale = Vector2.ONE * 0.16   # ~77px 世界尺寸
			add_child(_spr)

	func harvest() -> void:
		has_berries = false
		if _spr != null:
			_spr.texture = load(TEX_EMPTY)
		var t := create_tween()
		t.tween_property(self, "scale", Vector2(1.15, 0.85), 0.1)
		t.tween_property(self, "scale", Vector2.ONE, 0.12)
		queue_redraw()

	func _draw() -> void:
		if _spr != null:
			return
		draw_circle(Vector2(0, 10), 20.0, Color(0, 0, 0, 0.25))          # 影
		draw_circle(Vector2(-13, 2), 17.0, Color("3c6c46"))
		draw_circle(Vector2(11, 4), 15.0, Color("467950"))
		draw_circle(Vector2(0, -8), 16.0, Color("4c8455"))
		if has_berries:
			for p in [Vector2(-10, -6), Vector2(8, -2), Vector2(0, 6)]:
				draw_circle(p, 4.5, Color("f2a65a"))
				draw_circle(p + Vector2(-1, -1), 1.5, Color("ffd9a0"))

## D4 秘寶:發光的單字卡(脈動光暈)
class TreasureNode extends Control:
	var _t := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var pulse := 0.5 + 0.5 * sin(_t * 3.0)
		for i in range(5):
			draw_circle(Vector2.ZERO, 34.0 - i * 5.0,
				Color(0.62, 0.91, 1.0, 0.05 + 0.04 * pulse))
		var bob := sin(_t * 2.2) * 4.0
		var r := Rect2(-13, -19 + bob, 26, 38)
		draw_rect(r, Color("fdf6e3"))
		draw_rect(r, Color("9fe8ff"), false, 2.0)
		draw_line(Vector2(-7, -6 + bob), Vector2(7, -6 + bob), Color("8aa0b8"), 2.0)
		draw_line(Vector2(-7, 2 + bob), Vector2(7, 2 + bob), Color("c3b299"), 2.0)

## D4 NPC(專屬村民圖;缺圖退回幼獸染灰佔位)
class NpcNode extends Control:
	const FALLBACK := "res://assets/characters/pixel/capy_s1_sage_base.png"

	func _init(npc_name: String, sprite_path := "") -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var path := sprite_path if ResourceLoader.exists(sprite_path) else FALLBACK
		if ResourceLoader.exists(path):
			var spr := Sprite2D.new()
			spr.texture = load(path)
			spr.scale = Vector2.ONE * 0.14
			if path == FALLBACK:
				spr.modulate = Color(0.92, 0.88, 0.80, 1.0)   # 佔位:微灰 = 村民感
			add_child(spr)
		var tag := Label.new()
		tag.text = "? " + npc_name
		tag.add_theme_font_size_override("font_size", 20)
		tag.add_theme_color_override("font_color", Color("ffe28a"))
		tag.position = Vector2(-70, -74)
		tag.size = Vector2(140, 26)
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(tag)

class MapPlayer extends Area2D:
	const WALK_SEQ := [0, 1, 2, 1]      # 踏步循環(中間 = 合腳)
	const STEP_TIME := 0.16
	const TARGET_H := 96.0

	var _spr: Sprite2D
	var _frames: Dictionary = {}        # "down"/"up"/"side" -> [Texture2D ×3]
	var _scales: Dictionary = {}
	var _has_anim := false
	var _facing := "down"
	var _flip := false
	var _step_t := 0.0
	var _seq_i := 0
	var _moving := false

	func _init() -> void:
		var cs := CollisionShape2D.new()
		var sh := CircleShape2D.new()
		sh.radius = 34.0
		cs.shape = sh
		add_child(cs)
		_load_frames()
		_spr = Sprite2D.new()
		if _has_anim:
			_apply_frame()
		elif ResourceLoader.exists("res://assets/characters/warrior_front.png"):
			_spr.texture = load("res://assets/characters/warrior_front.png")
			_spr.scale = Vector2.ONE * 0.09
		add_child(_spr)

	func _load_frames() -> void:
		var paths := {
			"down": "res://assets/characters/walk_down.png",
			"up": "res://assets/characters/walk_up.png",
			"side": "res://assets/characters/walk_side.png",
		}
		for k in paths:
			if not ResourceLoader.exists(paths[k]):
				return
		for k in paths:
			var tex: Texture2D = load(paths[k])
			var w := floorf(tex.get_width() / 3.0)
			var h := float(tex.get_height())
			var arr: Array = []
			for i in range(3):
				var at := AtlasTexture.new()
				at.atlas = tex
				at.region = Rect2(i * w, 0, w, h)
				arr.append(at)
			_frames[k] = arr
			# 依實際內容高度歸一化(三條的角色佔比不同)
			var content_h := h
			var img: Image = tex.get_image()
			if img != null:
				var used := img.get_used_rect()
				if used.size.y > 0:
					content_h = float(used.size.y)
			_scales[k] = TARGET_H / content_h
		_has_anim = true

	## 由地圖每幀餵入移動方向;切換朝向 + 推進踏步
	func set_motion(dir: Vector2, delta: float) -> void:
		_moving = dir.length() > 0.05
		if _moving:
			if absf(dir.x) >= absf(dir.y):
				_facing = "side"
				_flip = dir.x < 0.0
			else:
				_facing = "up" if dir.y < 0.0 else "down"
			_step_t += delta
			if _step_t >= STEP_TIME:
				_step_t = 0.0
				_seq_i = (_seq_i + 1) % WALK_SEQ.size()
		else:
			_seq_i = 0
			_step_t = 0.0
		if _has_anim:
			_apply_frame()
		else:
			_spr.flip_h = _facing == "side" and _flip

	func _apply_frame() -> void:
		var frame: int = WALK_SEQ[_seq_i] if _moving else 1
		_spr.texture = _frames[_facing][frame]
		_spr.scale = Vector2.ONE * float(_scales[_facing])
		_spr.flip_h = _facing == "side" and _flip

	func _draw() -> void:
		if _has_anim or _spr.texture != null:
			return
		draw_circle(Vector2(-12, -28), 9.0, Color("9a774e"))
		draw_circle(Vector2(12, -28), 9.0, Color("9a774e"))
		draw_circle(Vector2.ZERO, 34.0, Color("b08a5c"))
		draw_circle(Vector2(-9, -6), 4.0, Color("241f38"))
		draw_circle(Vector2(9, -6), 4.0, Color("241f38"))
		draw_circle(Vector2(0, 10), 5.0, Color("6e573a"))

class WanderMonster extends Area2D:
	const SENSE_R := 160.0             # D1 感應圈半徑
	const CHASE_MULT := 1.5            # 追擊加速倍率

	var data: Dictionary
	var active := true
	var _target := 0
	var _has_sprite := false
	var _spr: Sprite2D
	var _bob_phase := 0.0
	var _chase_pos := Vector2.INF      # 玩家位置(INF = 不追)
	var _alert: Label = null           # 「!」驚嘆號

	## 由地圖每幀餵入玩家位置;圈內 → 追擊
	func sense_player(p: Vector2) -> void:
		var in_range := position.distance_to(p) <= SENSE_R
		if in_range and _chase_pos == Vector2.INF:
			_show_alert()
		_chase_pos = p if in_range else Vector2.INF

	func _show_alert() -> void:
		if _alert == null:
			_alert = Label.new()
			_alert.text = "!"
			_alert.add_theme_font_size_override("font_size", 42)
			_alert.add_theme_color_override("font_color", Color("ff6b6b"))
			_alert.position = Vector2(-8, -128)
			add_child(_alert)
		_alert.visible = true
		_alert.scale = Vector2(0.3, 0.3)
		var t := create_tween()
		t.tween_property(_alert, "scale", Vector2.ONE, 0.18) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	func _init(d: Dictionary) -> void:
		data = d
		position = (d["waypoints"] as Array)[0]
		_bob_phase = randf() * TAU
		var is_boss: bool = d.get("boss", false)
		var cs := CollisionShape2D.new()
		var sh := CircleShape2D.new()
		sh.radius = 56.0 if is_boss else 40.0
		cs.shape = sh
		add_child(cs)
		var sp := String(d.get("sprite", ""))
		if sp != "" and ResourceLoader.exists(sp):
			_spr = Sprite2D.new()
			_spr.texture = load(sp)
			_spr.scale = Vector2.ONE * (0.13 if is_boss else 0.085)
			add_child(_spr)
			_has_sprite = true
		var tag := Label.new()
		tag.text = ("★ " + String(d["name"])) if is_boss else String(d["name"])
		tag.add_theme_font_size_override("font_size", 24 if is_boss else 20)
		tag.add_theme_color_override("font_color",
			Color("ffe28a") if is_boss else Color("d8d8e8"))
		tag.position = Vector2(-90, -104) if is_boss else Vector2(-70, -78)
		tag.size = Vector2(180, 28)
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(tag)

	func _process(delta: float) -> void:
		if not active:
			return
		var wps: Array = data["waypoints"]
		var t: Vector2 = wps[_target]
		if _chase_pos != Vector2.INF:
			t = _chase_pos   # D1:圈內加速追擊玩家
			position = position.move_toward(t, float(data["speed"]) * CHASE_MULT * delta)
		else:
			if _alert != null:
				_alert.visible = false
			position = position.move_toward(t, float(data["speed"]) * delta)
			if position.distance_to(t) < 2.0:
				_target = (_target + 1) % wps.size()
		if _has_sprite:
			# 浮動呼吸感:上下漂 + 輕微擠壓
			var s := sin(Time.get_ticks_msec() / 1000.0 * 3.0 + _bob_phase)
			_spr.position.y = s * 5.0
			_spr.scale.y = _spr.scale.x * (1.0 + s * 0.03)
		if _spr != null:
			# 面向移動方向(往左翻面)
			_spr.flip_h = (t.x - position.x) < -1.0

	func _draw() -> void:
		if _has_sprite:
			return
		var c: Color = data["color"]
		var k := 1.5 if data.get("boss", false) else 1.0
		draw_circle(Vector2.ZERO, 38.0 * k, Color(c, 0.35))
		draw_circle(Vector2.ZERO, 28.0 * k, c)
		draw_circle(Vector2(-9.0 * k, -5.0 * k), 5.0 * k, Color("241f38"))
		draw_circle(Vector2(9.0 * k, -5.0 * k), 5.0 * k, Color("241f38"))
