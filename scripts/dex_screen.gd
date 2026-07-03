extends Control
## DexScreen ── CAPYBARA DEX 圖鑑(米紙印刷風,對齊海報版式)
## 點亮規則:蛋=永遠 / 裂蛋・史萊姆=已孵化 /
## 職業×階 = 該軸分數 ≥ DEX_AXIS_THRESHOLDS[階-1](各軸各自點亮自己的進化線)/
## #21 調和 = 六軸皆 ≥60。

signal back_to_village

const PAPER := Color("FBF3E4")
const INK := Color("4a3b2a")
const JOBS := ["bard", "sage", "idol", "knight", "monk", "ranger"]

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = PAPER
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	margin.add_child(root)

	# 頂列:返回 + 標題 + 收集數
	var top := HBoxContainer.new()
	root.add_child(top)
	var back := Button.new()
	back.text = "← 回村"
	back.custom_minimum_size = Vector2(120, 56)
	back.add_theme_font_size_override("font_size", 22)
	UiIcons.paper_button(back)
	back.pressed.connect(func() -> void: back_to_village.emit())
	top.add_child(back)
	var title := Label.new()
	title.text = "CAPYBARA DEX"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", INK)
	top.add_child(title)
	var count := Label.new()
	var entries := _entries()
	var lit := 0
	for e in entries:
		if e["unlocked"]:
			lit += 1
	count.text = "%d/%d" % [lit, entries.size()]
	count.add_theme_font_size_override("font_size", 24)
	count.add_theme_color_override("font_color", INK)
	count.custom_minimum_size = Vector2(120, 0)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top.add_child(count)

	var sub := Label.new()
	sub.text = "水豚圖鑑 ── 在 App 練六象限,點亮每一條進化線"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 18)
	sub.add_theme_color_override("font_color", Color(INK.r, INK.g, INK.b, 0.6))
	root.add_child(sub)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)
	for e in entries:
		grid.add_child(_cell(e))

## 21 格定義(編號對齊海報)
func _entries() -> Array:
	var out: Array = []
	var hatched := GameState.hatched
	out.append(_e(1, "沉睡的蛋", GameState.capy_sprite("", -1), true))
	out.append(_e(2, "裂光的蛋", "res://assets/characters/pixel/capy_egg_crack_base.png", hatched))
	out.append(_e(3, "史萊姆水豚", GameState.capy_sprite("", 0), hatched))
	var n := 4
	for stage in range(1, 4):
		for j in JOBS:
			if stage == 3 and j == "ranger":
				continue   # 遊俠終階 = #21 調和
			var cls := _cls_of(j)
			var unlocked: bool = GameState.axis_score(String(cls["axis"])) \
				>= float(GameState.DEX_AXIS_THRESHOLDS[stage - 1])
			var nm := "%s・%s" % [String(cls["name"]).replace("水豚", ""), GameState.STAGE_NAME[stage]]
			out.append(_e(n, nm, GameState.capy_sprite(j, stage), unlocked))
			n += 1
	out.append(_e(21, "五行調和・彩虹水豚", GameState.capy_sprite("ranger", 3),
		GameState.harmony_unlocked()))
	if GameState.dev_mode:   # DEV:圖鑑全開
		for e in out:
			e["unlocked"] = true
	return out

func _cls_of(job: String) -> Dictionary:
	for c in GameState.CLASSES:
		if String(c["id"]) == job:
			return c
	return GameState.CLASSES[0]

func _e(num: int, nm: String, path: String, unlocked: bool) -> Dictionary:
	return {"num": num, "name": nm, "path": path, "unlocked": unlocked}

func _cell(e: Dictionary) -> Control:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL   # 三欄均分寬度
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1, 1, 1, 0.5)
	style.border_color = INK
	style.set_border_width_all(3)
	style.set_content_margin_all(6)
	panel.add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	panel.add_child(box)

	var numl := Label.new()
	numl.text = "#%02d" % int(e["num"])
	numl.add_theme_font_size_override("font_size", 16)
	numl.add_theme_color_override("font_color", INK)
	box.add_child(numl)

	var tr := TextureRect.new()
	tr.custom_minimum_size = Vector2(170, 150)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if ResourceLoader.exists(String(e["path"])):
		tr.texture = load(String(e["path"]))
	if not e["unlocked"]:
		tr.modulate = Color(0.22, 0.19, 0.16, 0.85)   # 剪影
	box.add_child(tr)

	var nm := Label.new()
	nm.text = String(e["name"]) if e["unlocked"] else "???"
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.add_theme_font_size_override("font_size", 16)
	nm.add_theme_color_override("font_color",
		INK if e["unlocked"] else Color(INK.r, INK.g, INK.b, 0.45))
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(nm)
	return panel
