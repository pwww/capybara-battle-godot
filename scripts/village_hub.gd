extends Control
## VillageHub ── 主畫面即村莊廣場(GAME_CONTEXT.md 3.1 簡版)
## 言語泉(亮度 = 收卡進度)+ 三個入口:村口/背包水豚/告示板。
## 程式建 UI;正式版改用 .tscn + 美術。

signal enter_map
signal open_deck
signal open_dex
signal replay_intro
signal enter_training

const DIM := Color("4a4468")      # 泉黯淡時
const BRIGHT := Color("9fe8ff")   # 泉全亮時

var _fountain: FountainView
var _fountain_sub: Label
var _lv_label: Label
var _xp_bar: ProgressBar
var _fireflies: CPUParticles2D

func _process(_delta: float) -> void:
	if _fireflies:
		_fireflies.position = Vector2(size.x / 2.0, size.y + 16.0)
		_fireflies.emission_rect_extents.x = maxf(size.x / 2.0, 1.0)

func _ready() -> void:
	# 村莊廣場背景 + 村莊 BGM
	if ResourceLoader.exists("res://assets/bg/village_hub.png"):
		var bgt := TextureRect.new()
		bgt.texture = load("res://assets/bg/village_hub.png")
		bgt.set_anchors_preset(Control.PRESET_FULL_RECT)
		bgt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bgt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bgt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bgt.modulate = Color(1, 1, 1, 0.85)   # 壓暗一點讓 UI 浮起來
		add_child(bgt)
	AudioManager.play_music("res://audio/bgm/village.mp3")
	_check_inbox()   # App → 遊戲通知(user://inbox.json)

	# 環境螢火(暖色光點緩緩上飄,讓村莊有生命感)
	_fireflies = CPUParticles2D.new()
	_fireflies.amount = 26
	_fireflies.lifetime = 8.0
	_fireflies.preprocess = 7.0
	_fireflies.spread = 18.0
	_fireflies.direction = Vector2(0, -1)
	_fireflies.gravity = Vector2(0, -5)
	_fireflies.initial_velocity_min = 6.0
	_fireflies.initial_velocity_max = 20.0
	_fireflies.scale_amount_min = 1.5
	_fireflies.scale_amount_max = 3.5
	_fireflies.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_fireflies.emission_rect_extents = Vector2(360, 12)
	_fireflies.color = Color(1.0, 0.82, 0.45, 0.5)
	add_child(_fireflies)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	margin.add_child(root)

	# 右上設定區
	var header := HBoxContainer.new()
	root.add_child(header)
	var hspacer := Control.new()
	hspacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(hspacer)
	var gear := Button.new()
	gear.text = "設定"
	gear.icon = UiIcons.tex("gear")
	gear.add_theme_constant_override("icon_max_width", 28)
	gear.add_theme_font_size_override("font_size", 24)
	gear.custom_minimum_size = Vector2(130, 60)
	gear.pressed.connect(_open_settings)
	header.add_child(gear)

	var title := Label.new()
	title.text = "카피바라 마을"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 58)
	title.add_theme_color_override("font_color", Color("d9b285"))
	root.add_child(title)

	var sub := Label.new()
	sub.text = "水豚村 ・ 把光找回來"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 26)
	sub.add_theme_color_override("font_color", Color("9d93b8"))
	root.add_child(sub)

	# ── 言語泉(點擊 → 進度總覽)──
	_fountain = FountainView.new()
	_fountain.custom_minimum_size = Vector2(0, 300)
	_fountain.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_fountain.pressed.connect(_show_progress)
	root.add_child(_fountain)

	_fountain_sub = Label.new()
	_fountain_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fountain_sub.add_theme_font_size_override("font_size", 24)
	_fountain_sub.add_theme_color_override("font_color", Color("9d93b8"))
	root.add_child(_fountain_sub)

	# ── 練功場(村長陪練,最低難度,純練習)──
	var train_btn := Button.new()
	train_btn.text = "練功場 ・ 村長陪練(最簡單)"
	train_btn.custom_minimum_size = Vector2(0, 64)
	train_btn.add_theme_font_size_override("font_size", 24)
	train_btn.add_theme_color_override("font_color", Color("9fe8ff"))
	train_btn.pressed.connect(func() -> void: enter_training.emit())
	root.add_child(train_btn)

	# ── 三個入口 ──
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	root.add_child(row)

	row.add_child(_entrance("村口\n出發冒險", Color("ffb85c"),
		func() -> void: enter_map.emit(), "map"))
	row.add_child(_entrance("背包水豚\n單字本・卡組", Color("8ea7ff"),
		func() -> void: open_deck.emit(), "card"))
	row.add_child(_entrance("圖鑑\nDEX", Color("E6E6FA"),
		func() -> void: open_dex.emit(), "book"))
	row.add_child(_entrance("告示板\n設定", Color("b9e07e"), _open_settings, "gear"))

	# ── 等級 / 經驗 ──
	var lv_row := HBoxContainer.new()
	lv_row.add_theme_constant_override("separation", 12)
	root.add_child(lv_row)

	_lv_label = Label.new()
	_lv_label.add_theme_font_size_override("font_size", 28)
	lv_row.add_child(_lv_label)

	_xp_bar = ProgressBar.new()
	_xp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_xp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_xp_bar.custom_minimum_size = Vector2(0, 20)
	_xp_bar.show_percentage = false
	lv_row.add_child(_xp_bar)

	_refresh()

func _entrance(text: String, color: Color, on_press: Callable, icon := "") -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 120)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_text = true   # 四入口均分寬度,文字過長時裁切而非撐爆版面
	b.add_theme_font_size_override("font_size", 22)
	b.add_theme_color_override("font_color", color)
	if icon != "":
		b.icon = UiIcons.tex(icon)
		b.add_theme_constant_override("icon_max_width", 26)
	b.pressed.connect(on_press)
	return b

func _refresh() -> void:
	var ratio := GameState.fountain_ratio()
	_fountain.set_ratio(ratio)
	_fountain_sub.text = "卡片發光中:%d / %d ・ 泉的亮度 %d%%" % [
		GameState.collected_count(), GameState.TOTAL_CARDS, int(ratio * 100.0),
	]
	_lv_label.text = "Lv %d" % GameState.level
	if GameState.level >= GameState.MAX_LEVEL:
		_xp_bar.max_value = 1
		_xp_bar.value = 1
	else:
		_xp_bar.max_value = GameState.xp_to_next(GameState.level)
		_xp_bar.value = GameState.xp

func _show_progress() -> void:
	var lines: Array[String] = []
	lines.append("已收集卡片:%d / %d" % [GameState.collected_count(), GameState.TOTAL_CARDS])
	lines.append("總星數:%d ★" % GameState.total_stars())
	if GameState.level >= GameState.MAX_LEVEL:
		lines.append("等級:Lv %d(已達上限)" % GameState.level)
	else:
		lines.append("等級:Lv %d(%d / %d XP)" % [
			GameState.level, GameState.xp, GameState.xp_to_next(GameState.level),
		])
	lines.append("")
	lines.append("── 地圖區域 ──")
	for r in GameState.REGIONS:
		var mark := "▶ 可前往" if GameState.region_unlocked(r) else "✖ Lv%d 解鎖" % int(r["lv"])
		lines.append("%s %s" % [r["name"], mark])
	_dialog("言語泉 ・ 進度", "\n".join(lines))

const SettingsPanel := preload("res://scripts/settings_panel.gd")

## App 通知:讀 user://inbox.json({"message": "", "unlocks": [...]}),顯示後刪檔
const INBOX_PATH := "user://inbox.json"

func _check_inbox() -> void:
	if not FileAccess.file_exists(INBOX_PATH):
		return
	var f := FileAccess.open(INBOX_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f = null
	DirAccess.remove_absolute(INBOX_PATH)
	if not (parsed is Dictionary):
		return
	var msg := String(parsed.get("message", ""))
	var unlocks: Array = parsed.get("unlocks", [])
	if msg.is_empty() and unlocks.is_empty():
		return
	# 通知橫幅(頂部滑入,點擊或 6 秒後消失)
	var note := PanelContainer.new()
	UiIcons.board_panel(note)
	note.set_anchors_preset(Control.PRESET_TOP_WIDE)
	note.offset_left = 30
	note.offset_right = -30
	note.offset_top = -220
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	var title := Label.new()
	title.text = "來自水豚村的信"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", UiIcons.ORANGE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var body := Label.new()
	body.text = msg if not msg.is_empty() else "有新的東西解鎖了!"
	if not unlocks.is_empty():
		body.text += "\n新解鎖:" + "、".join(PackedStringArray(unlocks))
	body.add_theme_font_size_override("font_size", 18)
	body.add_theme_color_override("font_color", UiIcons.INK)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(body)
	note.add_child(box)
	add_child(note)
	AudioManager.play_sfx("victory")
	var t := create_tween()
	t.tween_property(note, "offset_top", 16.0, 0.4) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(6.0)
	t.tween_property(note, "offset_top", -220.0, 0.3)
	t.tween_callback(note.queue_free)
	note.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			note.queue_free())

func _open_settings() -> void:
	var p := SettingsPanel.new()
	p.replay_intro_requested.connect(func() -> void:
		p.queue_free()
		replay_intro.emit())
	add_child(p)

func _dialog(title: String, text: String) -> void:
	var d := AcceptDialog.new()
	d.title = title
	d.dialog_text = text
	d.ok_button_text = "知道了"
	d.get_label().add_theme_font_size_override("font_size", 26)
	d.get_ok_button().add_theme_font_size_override("font_size", 26)
	add_child(d)
	d.popup_centered()
	d.confirmed.connect(d.queue_free)
	d.canceled.connect(d.queue_free)

# ─────────────────────────── 言語泉(發光池 + 漣漪 + 浮卡 + 光點)───────────────────────────

class FountainView extends Control:
	signal pressed
	const POOL := Color("9fe8ff")

	var _t := 0.0
	var _ratio := 0.0
	var _spark: CPUParticles2D
	var _cards: Array = []
	var _label: Label

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		_spark = CPUParticles2D.new()
		_spark.amount = 24
		_spark.lifetime = 2.8
		_spark.preprocess = 2.0
		_spark.spread = 26.0
		_spark.direction = Vector2(0, -1)
		_spark.gravity = Vector2(0, -16)
		_spark.initial_velocity_min = 16.0
		_spark.initial_velocity_max = 44.0
		_spark.scale_amount_min = 2.0
		_spark.scale_amount_max = 5.0
		_spark.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		_spark.emission_rect_extents = Vector2(95, 8)
		_spark.color = POOL
		add_child(_spark)
		for i in range(4):
			var card := ColorRect.new()
			card.color = Color("efe6cf")
			card.size = Vector2(32, 44)
			card.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(card)
			_cards.append({"node": card, "phase": randf() * TAU, "ox": (float(i) - 1.5) * 66.0})
		_label = Label.new()
		_label.text = "★ 言語泉 ★"
		_label.add_theme_font_size_override("font_size", 40)
		_label.add_theme_color_override("font_color", POOL)
		_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_label)

	func set_ratio(r: float) -> void:
		_ratio = clampf(r, 0.0, 1.0)
		var b := 0.35 + 0.65 * _ratio
		_spark.color = Color(POOL.r, POOL.g, POOL.b, b)
		_spark.amount = int(10 + 26 * _ratio)
		_label.add_theme_color_override("font_color",
			Color("4a4468").lerp(POOL, _ratio))

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			pressed.emit()

	## 泉心對齊背景畫的泉(村莊 bg 的池心約在本節點高度 1/3 處)
	const POOL_RATIO := 0.33

	func _process(delta: float) -> void:
		_t += delta
		var cx := size.x / 2.0
		var pool_y := size.y * POOL_RATIO
		_spark.position = Vector2(cx, pool_y)
		for d in _cards:
			var card: ColorRect = d["node"]
			var bob := sin(_t * 1.4 + float(d["phase"])) * 11.0
			card.position = Vector2(cx + float(d["ox"]) - card.size.x / 2.0, pool_y - 70.0 + bob)
			card.modulate = Color(1, 1, 1, 0.45 + 0.55 * _ratio)
		_label.position = Vector2(0, pool_y + 120.0)
		_label.size = Vector2(size.x, 50)
		queue_redraw()

	func _draw() -> void:
		# 批B 起:池體/石框由 village_hub.png 像素背景繪出,
		# 這裡只疊「亮度光暈 + 漣漪」(亮度 = 收卡進度)。
		var cx := size.x / 2.0
		var pool := Vector2(cx, size.y * POOL_RATIO)
		var b := 0.25 + 0.75 * _ratio
		for i in range(8):
			var r := 150.0 - i * 16.0
			draw_circle(pool, r, Color(POOL.r, POOL.g, POOL.b, 0.045 * b))
		for k in range(3):
			var tt := fmod(_t * 0.5 + float(k) / 3.0, 1.0)
			var rx := 28.0 + tt * 96.0
			_ell_line(pool, rx, rx * 0.34, Color(POOL.r, POOL.g, POOL.b, (1.0 - tt) * 0.4 * b), 2.0)

	func _ell_pts(c: Vector2, rx: float, ry: float) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for i in range(41):
			var a := TAU * i / 40.0
			pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
		return pts

	func _ell_fill(c: Vector2, rx: float, ry: float, col: Color) -> void:
		draw_colored_polygon(_ell_pts(c, rx, ry), col)

	func _ell_line(c: Vector2, rx: float, ry: float, col: Color, w: float) -> void:
		draw_polyline(_ell_pts(c, rx, ry), col, w)
