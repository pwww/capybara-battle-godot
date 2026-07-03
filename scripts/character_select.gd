extends Control
## MyCapybara ──「我的水豚」狀態頁(取代舊選角)
## 職業由六軸主軸判定、形態由六軸總和進化(六象限計劃書 §4/§5)。
## 內容:進化立繪舞台 + 六軸像素雷達 + 進化進度 + 孵蛋/出發。

signal start_battle

var _stage: StageView
var _radar: RadarView
var _name_lbl: Label
var _role_lbl: Label
var _stage_lbl: Label
var _skill_lbl: Label
var _orange_lbl: Label
var _evo_bar: ProgressBar
var _evo_lbl: Label
var _action_btn: Button
var _evo_thumbs: Array = []   # [{stage, rect, frame}]
var _dev_btns: Dictionary = {}   # DEV 自由選角:job_id -> Button

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color("1c1830")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)

	var logo := Label.new()
	logo.text = "CAPYBARA DEX"
	logo.add_theme_font_size_override("font_size", 18)
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	logo.add_theme_color_override("font_color", Color("d9b285"))
	root.add_child(logo)
	var title := Label.new()
	title.text = "我的水豚"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 40)
	root.add_child(title)

	# 舞台(左)+ 雷達(右)
	var mid := HBoxContainer.new()
	mid.add_theme_constant_override("separation", 8)
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(mid)
	_stage = StageView.new()
	_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.custom_minimum_size = Vector2(340, 340)
	mid.add_child(_stage)
	_radar = RadarView.new()
	_radar.custom_minimum_size = Vector2(310, 340)
	mid.add_child(_radar)

	_name_lbl = Label.new()
	_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_lbl.add_theme_font_size_override("font_size", 40)
	root.add_child(_name_lbl)
	_role_lbl = Label.new()
	_role_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_role_lbl.add_theme_font_size_override("font_size", 20)
	_role_lbl.add_theme_color_override("font_color", Color("9d93b8"))
	root.add_child(_role_lbl)

	# 進化進度(六軸總和 0–600)
	_evo_lbl = Label.new()
	_evo_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_evo_lbl.add_theme_font_size_override("font_size", 20)
	_evo_lbl.add_theme_color_override("font_color", Color("9fe8ff"))
	root.add_child(_evo_lbl)
	_evo_bar = ProgressBar.new()
	_evo_bar.custom_minimum_size = Vector2(0, 18)
	_evo_bar.show_percentage = false
	root.add_child(_evo_bar)

	# 進化線縮圖(蛋 → s0 → s1 → s2 → s3)
	var evo_row := HBoxContainer.new()
	evo_row.add_theme_constant_override("separation", 8)
	evo_row.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(evo_row)
	for st in range(-1, 4):
		var fr := PanelContainer.new()
		var tr := TextureRect.new()
		tr.custom_minimum_size = Vector2(96, 96)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		fr.add_child(tr)
		evo_row.add_child(fr)
		_evo_thumbs.append({"stage": st, "rect": tr, "frame": fr})

	# DEV・自由選角(設定 → 六象限除錯 → Dev Mode 開啟後出現)
	if GameState.dev_mode:
		var jrow := HBoxContainer.new()
		jrow.alignment = BoxContainer.ALIGNMENT_CENTER
		jrow.add_theme_constant_override("separation", 6)
		var auto_btn := Button.new()
		auto_btn.text = "主軸"
		auto_btn.custom_minimum_size = Vector2(80, 80)
		auto_btn.add_theme_font_size_override("font_size", 20)
		auto_btn.pressed.connect(func() -> void:
			GameState.dev_job = ""
			GameState.save()
			_refresh())
		jrow.add_child(auto_btn)
		_dev_btns["_auto"] = auto_btn
		for c in GameState.CLASSES:
			var jid := String(c["id"])
			var b := Button.new()
			b.custom_minimum_size = Vector2(80, 80)
			b.expand_icon = true
			b.tooltip_text = String(c["name"])
			var sp := GameState.capy_sprite(jid, 1)
			if ResourceLoader.exists(sp):
				b.icon = load(sp)
			b.pressed.connect(func() -> void:
				AudioManager.play_sfx("flip")
				GameState.dev_job = jid
				GameState.save()
				_refresh())
			jrow.add_child(b)
			_dev_btns[jid] = b
		root.add_child(jrow)
		# DEV・進化階覆寫(自動/蛋/史萊姆/幼獸/立行/人形)
		var srow := HBoxContainer.new()
		srow.alignment = BoxContainer.ALIGNMENT_CENTER
		srow.add_theme_constant_override("separation", 6)
		var stages := [[-2, "自動"], [-1, "蛋"], [0, "史萊姆"], [1, "幼獸"], [2, "立行"], [3, "人形"]]
		for s in stages:
			var sv := int(s[0])
			var sb := Button.new()
			sb.text = String(s[1])
			sb.custom_minimum_size = Vector2(92, 52)
			sb.add_theme_font_size_override("font_size", 18)
			sb.pressed.connect(func() -> void:
				GameState.dev_stage = sv
				GameState.save()
				_refresh())
			srow.add_child(sb)
			_dev_btns["stage_%d" % sv] = sb
		root.add_child(srow)

	var info := PanelContainer.new()
	var ibox := VBoxContainer.new()
	ibox.add_theme_constant_override("separation", 4)
	_stage_lbl = _info_line(ibox, 22, Color("f3ecd9"))
	_skill_lbl = _info_line(ibox, 22, Color("ffb85c"))
	var orow := HBoxContainer.new()
	orow.alignment = BoxContainer.ALIGNMENT_CENTER
	orow.add_theme_constant_override("separation", 6)
	orow.add_child(UiIcons.icon_rect("orange", 26.0))
	_orange_lbl = Label.new()
	_orange_lbl.add_theme_font_size_override("font_size", 20)
	_orange_lbl.add_theme_color_override("font_color", Color("ffcf7a"))
	orow.add_child(_orange_lbl)
	ibox.add_child(orow)
	info.add_child(ibox)
	root.add_child(info)

	_action_btn = Button.new()
	_action_btn.custom_minimum_size = Vector2(0, 84)
	_action_btn.add_theme_font_size_override("font_size", 30)
	_action_btn.pressed.connect(_on_action)
	root.add_child(_action_btn)

	_refresh()

func _info_line(box: VBoxContainer, sz: int, col: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(l)
	return l

func _on_action() -> void:
	if not GameState.hatched:
		if GameState.hatch():
			AudioManager.play_sfx("victory")
			_refresh()
		return
	AudioManager.play_sfx("correct")
	GameState.selected_class = GameState.current_class()
	start_battle.emit()

func _refresh() -> void:
	var cls: Dictionary = GameState.current_class()
	var job := String(cls["id"])
	var col: Color = cls["color"]
	var stage := GameState.evo_stage()
	var s := GameState.axis_sum()

	# 舞台:未孵化顯示蛋(可孵時顯示裂光蛋)
	var sprite_path := GameState.current_sprite()
	if stage < 0 and GameState.can_hatch():
		sprite_path = "res://assets/characters/pixel/capy_egg_crack_base.png"
	var tex: Texture2D = null
	if ResourceLoader.exists(sprite_path):
		tex = load(sprite_path)
	_stage.set_figure(tex, null, "full", col)
	_radar.set_axes(GameState.six_axis, col)

	if stage < 0:
		_name_lbl.text = "沉睡的蛋"
		_name_lbl.add_theme_color_override("font_color", Color("d9b285"))
		_role_lbl.text = "在 App 學習賺橘子,喚醒你的水豚"
		_stage_lbl.text = "孵化需要 %d 顆橘子" % GameState.HATCH_COST
		_skill_lbl.text = ""
		_evo_lbl.text = "橘子 %d/%d" % [GameState.orange_balance, GameState.HATCH_COST]
		_evo_bar.max_value = GameState.HATCH_COST
		_evo_bar.value = GameState.orange_balance
		_action_btn.text = "孵化(%d 橘子)" % GameState.HATCH_COST
		_action_btn.icon = UiIcons.tex("orange")
		_action_btn.add_theme_constant_override("icon_max_width", 34)
		_action_btn.disabled = not GameState.can_hatch()
	else:
		_name_lbl.text = String(cls["name"])
		_name_lbl.add_theme_color_override("font_color", col)
		_role_lbl.text = "%s ── 主軸:%s" % [
			String(cls["role"]), String(GameState.AXIS_NAME[GameState.main_axis()])]
		_stage_lbl.text = "形態:%s ・ 選項 %d ・ 攻擊 %d ・ 回合 %ds" % [
			GameState.STAGE_NAME[stage], int(cls["opts"]), int(cls["atk"]), int(cls["turn"])]
		_skill_lbl.text = "技能:%s ── %s" % [cls["skill_name"], cls["skill_desc"]]
		if stage >= 3:
			_evo_lbl.text = "六軸總和 %d/600 ── 最終形態!" % int(s)
			_evo_bar.max_value = 600
			_evo_bar.value = s
		else:
			var next := GameState.evo_next_threshold()
			_evo_lbl.text = "六軸總和 %d ── 離下一階還差 %d" % [int(s), maxi(0, next - int(s))]
			_evo_bar.max_value = next
			_evo_bar.value = s
		_action_btn.text = "帶%s出發" % cls["name"]
		_action_btn.icon = UiIcons.tex("arrow")
		_action_btn.add_theme_constant_override("icon_max_width", 34)
		_action_btn.disabled = false
	_orange_lbl.text = "橘子 %d(待結算 %d)" % [GameState.orange_balance, GameState.orange_pending]
	if GameState.harmony_unlocked():
		_orange_lbl.text += " ・ 五行調和達成!"

	# DEV 選角/階段:目前選擇高亮
	if not _dev_btns.is_empty():
		var cur := String(cls["id"])
		for k in _dev_btns:
			var kid := String(k)
			var b: Button = _dev_btns[k]
			var on := false
			if kid.begins_with("stage_"):
				on = int(kid.trim_prefix("stage_")) == GameState.dev_stage
			else:
				on = (kid == cur and GameState.dev_job != "") \
					or (kid == "_auto" and GameState.dev_job == "")
			b.modulate = Color.WHITE if on else Color(0.55, 0.52, 0.66, 1.0)

	# 進化線縮圖:到達的亮、未到達的暗剪影
	for t in _evo_thumbs:
		var st := int(t["stage"])
		var tr: TextureRect = t["rect"]
		var p := GameState.capy_sprite(job, st)
		if ResourceLoader.exists(p):
			tr.texture = load(p)
		tr.modulate = Color.WHITE if st <= stage else Color(0.16, 0.15, 0.22, 1.0)

# ─────────────────────────── 六軸像素雷達 ───────────────────────────

class RadarView extends Control:
	var _axes: Dictionary = {}
	var _col := Color("ffb85c")

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_axes(axes: Dictionary, col: Color) -> void:
		_axes = axes.duplicate()
		_col = col
		queue_redraw()

	func _axis_color(a: String) -> Color:
		for c in GameState.CLASSES:
			if String(c["axis"]) == a:
				return c["color"]
		return Color.WHITE

	func _pt(center: Vector2, i: int, r: float) -> Vector2:
		var ang := -PI / 2.0 + TAU * float(i) / 6.0
		return center + Vector2(cos(ang), sin(ang)) * r

	func _draw() -> void:
		var center := Vector2(size.x / 2.0, size.y / 2.0 + 6.0)
		var rmax := minf(size.x, size.y) / 2.0 - 34.0
		# 同心六邊形網格(25/50/75/100)
		for ring in range(1, 5):
			var r := rmax * float(ring) / 4.0
			var pts := PackedVector2Array()
			for i in range(7):
				pts.append(_pt(center, i % 6, r))
			draw_polyline(pts, Color(1, 1, 1, 0.10 if ring < 4 else 0.28), 2.0)
		# 軸輻線 + 標籤
		var axes: Array = GameState.AXES
		for i in range(6):
			var a := String(axes[i])
			var tip := _pt(center, i, rmax)
			draw_line(center, tip, Color(1, 1, 1, 0.10), 2.0)
			var lbl := String(GameState.AXIS_NAME[a])
			var lp := _pt(center, i, rmax + 18.0)
			var fs := 14
			var w := lbl.length() * fs
			draw_string(get_theme_default_font(), lp + Vector2(-w / 2.0, fs / 2.0),
				lbl, HORIZONTAL_ALIGNMENT_CENTER, w, fs, _axis_color(a))
		# 數值多邊形(半透明填色 + 邊線 + 頂點)
		var poly := PackedVector2Array()
		for i in range(6):
			var v := clampf(float(_axes.get(String(axes[i]), 0.0)), 0.0, 100.0) / 100.0
			poly.append(_pt(center, i, rmax * v))
		draw_colored_polygon(poly, Color(_col.r, _col.g, _col.b, 0.28))
		var outline := poly.duplicate()
		outline.append(poly[0])
		draw_polyline(outline, Color(_col.r, _col.g, _col.b, 0.9), 3.0)
		for i in range(6):
			draw_circle(poly[i], 4.0, _axis_color(String(axes[i])))

# ─────────────────────────── 舞台(聚光 + 平台 + 呼吸立繪)───────────────────────────

class StageView extends Control:
	const FIG := 320.0
	const BREATH_HZ := 0.30

	var _t := 0.0
	var _fig: Control
	var _pa: TextureRect
	var _aura: CPUParticles2D
	var _col := Color("ffb85c")

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = false
		_aura = CPUParticles2D.new()
		_aura.amount = 24
		_aura.lifetime = 2.6
		_aura.preprocess = 1.5
		_aura.spread = 28.0
		_aura.direction = Vector2(0, -1)
		_aura.gravity = Vector2(0, -8)
		_aura.initial_velocity_min = 12.0
		_aura.initial_velocity_max = 34.0
		_aura.scale_amount_min = 2.0
		_aura.scale_amount_max = 4.5
		_aura.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		_aura.emission_rect_extents = Vector2(120, 14)
		_aura.color = _col
		add_child(_aura)
		_fig = Control.new()
		_fig.size = Vector2(FIG, FIG)
		_fig.pivot_offset = Vector2(FIG / 2.0, FIG)
		_fig.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pa = TextureRect.new()
		_pa.size = Vector2(FIG, FIG)
		_pa.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_pa.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_pa.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fig.add_child(_pa)
		add_child(_fig)

	func set_figure(tex_a: Texture2D, _tex_b: Texture2D, _mode: String, col: Color) -> void:
		_col = col
		_pa.texture = tex_a
		_pa.visible = tex_a != null
		_aura.color = Color(_col.r, _col.g, _col.b, 0.85)
		_t = 0.0
		queue_redraw()

	func _process(_delta: float) -> void:
		_t += _delta
		_fig.position.x = size.x / 2.0 - FIG / 2.0
		_fig.position.y = size.y * 0.5 - FIG / 2.0 - 10.0
		_aura.position = Vector2(size.x / 2.0, size.y * 0.5 + FIG / 2.0 - 46.0)
		var phase := 0.5 - 0.5 * cos(_t * TAU * BREATH_HZ)
		_fig.scale = Vector2(1.0 - 0.022 * phase, 1.0 + 0.045 * phase)
		queue_redraw()

	func _draw() -> void:
		var cx := size.x / 2.0
		var c := Vector2(cx, size.y * 0.5 - 6.0)
		for i in range(8):
			draw_circle(c, 225.0 - i * 22.0, Color(_col.r, _col.g, _col.b, 0.032))
		var feet := Vector2(cx, size.y * 0.5 + FIG / 2.0 - 22.0)
		_ellipse(feet + Vector2(0, 10), 150.0, 38.0, Color(0, 0, 0, 0.40))
		_ellipse(feet, 136.0, 32.0, Color(_col.r * 0.45, _col.g * 0.45, _col.b * 0.45, 0.65))
		_ellipse(feet - Vector2(0, 5), 130.0, 28.0, Color(_col.r * 0.7, _col.g * 0.7, _col.b * 0.7, 0.55))
		_ellipse(feet - Vector2(0, 9), 110.0, 22.0, Color(_col.r, _col.g, _col.b, 0.28))

	func _ellipse(center: Vector2, rx: float, ry: float, col: Color) -> void:
		var pts := PackedVector2Array()
		for i in range(33):
			var a := TAU * i / 32.0
			pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
		draw_colored_polygon(pts, col)
