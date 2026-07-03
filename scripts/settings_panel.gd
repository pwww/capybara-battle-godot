extends Control
## SettingsPanel ── 場景內設定面板(GAME_CONTEXT.md 3.1 告示板)
## 音量(主/樂/效)+ 難度 + 重看開場 + 教學詢問 + 版本。程式建 UI,套全域 8-bit 主題。

signal replay_intro_requested
signal closed

const VERSION := "Alpha 0.1"

var _diff_btns: Dictionary = {}   # id -> Button
var _ask_row: Control

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS

	# 半透明遮罩(點外面關閉)
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.03, 0.06, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			_close())
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(600, 0)
	UiIcons.board_panel(panel)   # 告示板:木框紙面(批D)
	center.add_child(panel)

	var pad := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 10)
	panel.add_child(pad)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	pad.add_child(box)

	var title := Label.new()
	title.text = "告示板 ・ 設定"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 38)
	title.add_theme_color_override("font_color", UiIcons.INK)
	box.add_child(title)

	# ── 音量 ──
	box.add_child(_section("音量"))
	box.add_child(_volume_row("主音量", "vol_master"))
	box.add_child(_volume_row("音樂", "vol_music"))
	box.add_child(_volume_row("音效", "vol_sfx"))

	# ── 難度 ──
	box.add_child(_section("難度"))
	var drow := HBoxContainer.new()
	drow.add_theme_constant_override("separation", 10)
	box.add_child(drow)
	for diff in GameState.DIFFICULTIES:
		var b := Button.new()
		b.text = String(diff["name"])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 24)
		UiIcons.paper_button(b)
		var id := String(diff["id"])
		b.pressed.connect(func() -> void: _pick_difficulty(id))
		_diff_btns[id] = b
		drow.add_child(b)
	_refresh_difficulty()
	var dhint := Label.new()
	dhint.text = "影響你的攻擊力、對手反應速度與攻擊力。"
	dhint.add_theme_font_size_override("font_size", 20)
	dhint.add_theme_color_override("font_color", UiIcons.INK_SOFT)
	dhint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(dhint)

	# ── 其他 ──
	box.add_child(_section("其他"))
	var replay := Button.new()
	replay.text = "重看開場分鏡"
	replay.add_theme_font_size_override("font_size", 24)
	UiIcons.paper_button(replay)
	replay.pressed.connect(func() -> void:
		replay_intro_requested.emit())
	box.add_child(replay)

	_ask_row = Button.new()
	(_ask_row as Button).text = "恢復「開戰前詢問教學」"
	(_ask_row as Button).add_theme_font_size_override("font_size", 24)
	UiIcons.paper_button(_ask_row as Button)
	(_ask_row as Button).pressed.connect(func() -> void:
		GameState.tutorial_ask_off = false
		GameState.save()
		_ask_row.visible = false)
	_ask_row.visible = GameState.tutorial_ask_off
	box.add_child(_ask_row)

	# ── 六象限除錯(Alpha:模擬 App profile;正式版由 App bridge 注入)──
	var dbg_toggle := Button.new()
	dbg_toggle.text = "▸ 六象限除錯(模擬 App 資料)"
	dbg_toggle.add_theme_font_size_override("font_size", 20)
	UiIcons.paper_button(dbg_toggle)
	box.add_child(dbg_toggle)
	var dbg_box := VBoxContainer.new()
	dbg_box.add_theme_constant_override("separation", 4)
	dbg_box.visible = false
	box.add_child(dbg_box)
	dbg_toggle.pressed.connect(func() -> void:
		dbg_box.visible = not dbg_box.visible
		dbg_toggle.text = ("▾" if dbg_box.visible else "▸") + " 六象限除錯(模擬 App 資料)")
	var dev_toggle := CheckButton.new()
	dev_toggle.text = "Dev Mode:全解鎖+自由選角"
	dev_toggle.button_pressed = GameState.dev_mode
	dev_toggle.add_theme_font_size_override("font_size", 18)
	dev_toggle.add_theme_color_override("font_color", UiIcons.INK)
	dev_toggle.add_theme_color_override("font_pressed_color", UiIcons.INK)
	dev_toggle.add_theme_color_override("font_hover_color", UiIcons.INK)
	dev_toggle.toggled.connect(func(on: bool) -> void:
		GameState.dev_mode = on
		GameState.save())
	dbg_box.add_child(dev_toggle)
	for axis in GameState.AXES:
		dbg_box.add_child(_axis_row(String(axis)))
	dbg_box.add_child(_orange_row())
	var dbg_hint := Label.new()
	dbg_hint.text = "調整後影響:職業(主軸)、進化階(總和)、圖鑑點亮、戰鬥屬性。"
	dbg_hint.add_theme_font_size_override("font_size", 16)
	dbg_hint.add_theme_color_override("font_color", UiIcons.INK_SOFT)
	dbg_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dbg_box.add_child(dbg_hint)

	# ── 版本 + 關閉 ──
	var ver := Label.new()
	ver.text = "水豚村奇遇記 ・ %s" % VERSION
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ver.add_theme_font_size_override("font_size", 18)
	ver.add_theme_color_override("font_color", UiIcons.INK_SOFT)
	box.add_child(ver)

	var close := Button.new()
	close.text = "關閉"
	close.add_theme_font_size_override("font_size", 26)
	close.custom_minimum_size = Vector2(0, 64)
	UiIcons.paper_button(close)
	close.pressed.connect(_close)
	box.add_child(close)

func _section(t: String) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", 22)
	l.add_theme_color_override("font_color", UiIcons.ORANGE)
	return l

func _volume_row(label: String, key: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var l := Label.new()
	l.text = label
	l.add_theme_font_size_override("font_size", 24)
	l.add_theme_color_override("font_color", UiIcons.INK)
	l.custom_minimum_size = Vector2(140, 0)
	row.add_child(l)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = GameState.get_volume(key)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pct := Label.new()
	pct.text = "%d%%" % int(round(s.value * 100.0))
	pct.add_theme_font_size_override("font_size", 22)
	pct.add_theme_color_override("font_color", UiIcons.INK)
	pct.custom_minimum_size = Vector2(70, 0)
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	s.value_changed.connect(func(v: float) -> void:
		AudioManager.preview_volume(key, v)
		pct.text = "%d%%" % int(round(v * 100.0)))
	s.drag_ended.connect(func(_changed: bool) -> void: GameState.save())
	row.add_child(s)
	row.add_child(pct)
	return row

func _axis_row(axis: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var l := Label.new()
	l.text = String(GameState.AXIS_NAME[axis])
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_color_override("font_color", UiIcons.INK)
	l.custom_minimum_size = Vector2(120, 0)
	row.add_child(l)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 100.0
	s.step = 1.0
	s.value = GameState.axis_score(axis)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var val := Label.new()
	val.text = "%d" % int(s.value)
	val.add_theme_font_size_override("font_size", 18)
	val.add_theme_color_override("font_color", UiIcons.INK)
	val.custom_minimum_size = Vector2(50, 0)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	s.value_changed.connect(func(v: float) -> void:
		GameState.six_axis[axis] = v
		val.text = "%d" % int(v))
	s.drag_ended.connect(func(_changed: bool) -> void: GameState.save())
	row.add_child(s)
	row.add_child(val)
	return row

func _orange_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(UiIcons.icon_rect("orange", 22.0))
	var l := Label.new()
	l.text = "橘子"
	l.add_theme_font_size_override("font_size", 18)
	l.add_theme_color_override("font_color", UiIcons.INK)
	l.custom_minimum_size = Vector2(92, 0)
	row.add_child(l)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 200.0
	s.step = 1.0
	s.value = float(GameState.orange_balance)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var val := Label.new()
	val.text = "%d" % GameState.orange_balance
	val.add_theme_font_size_override("font_size", 18)
	val.add_theme_color_override("font_color", UiIcons.INK)
	val.custom_minimum_size = Vector2(50, 0)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	s.value_changed.connect(func(v: float) -> void:
		GameState.orange_balance = int(v)
		val.text = "%d" % int(v))
	s.drag_ended.connect(func(_changed: bool) -> void: GameState.save())
	row.add_child(s)
	row.add_child(val)
	return row

func _pick_difficulty(id: String) -> void:
	GameState.difficulty = id
	GameState.save()
	_refresh_difficulty()

func _refresh_difficulty() -> void:
	for id in _diff_btns:
		var b: Button = _diff_btns[id]
		var on: bool = String(id) == GameState.difficulty
		b.disabled = on   # 當前難度反白(停用態 = 已選)
		b.add_theme_color_override("font_color",
			UiIcons.ORANGE if on else UiIcons.INK)
		b.add_theme_color_override("font_disabled_color", UiIcons.ORANGE)

func _close() -> void:
	closed.emit()
	queue_free()
