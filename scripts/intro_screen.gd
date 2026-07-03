extends Control
## IntroScreen ── 開場分鏡(GAME_CONTEXT.md 2,文字框版,美術後補)
## 點擊任意處推進,右上可跳過。結尾接首戰(年糕史萊姆)。

signal intro_finished(go_battle: bool)   # true = 進首戰,false = 跳過回村

const BEATS := [
	{"who": "", "text": "聽說深山裡有一座溫泉──\n泡過的人,說夢話都是韓文。", "visual": "霧"},
	{"who": "", "text": "你撥開霧氣,看見一塊石碑:\n「카피바라 마을」──水豚村。\n遠處的言語泉,光很微弱。", "visual": "碑"},
	{"who": "村長", "text": "旅人?!你怎麼穿過霧的……\n算了,既然來了,先聽我說。", "visual": "村長"},
	{"who": "村長", "text": "遺忘之霧把言語泉的單字卡偷走了。\n卡片只有被人「記得」,才會發光。", "visual": "★"},
	{"who": "村長", "text": "我們水豚打招呼都說──\n안녕하세요(你好)。\n來,你跟著唸一次?", "visual": "話"},
	{"who": "村長", "text": "好!這副入門卡組交給你,\n一共五十張,每一張都等著重新發光。", "visual": "卡"},
	{"who": "戰士水豚", "text": "讓我跟你一起去吧!\n我是村裡最熱血的水豚……\n雖然記性普通就是了。", "visual": "戰"},
	{"who": "戰士水豚", "text": "對了──這趟旅程,\n你想要多少挑戰?\n(之後可以在村裡的告示板調整)", "visual": "難度", "choice": true},
	{"who": "", "text": "話才說完──\n村口出現了一隻小小的遺忘怪!", "visual": "怪"},
]

var _idx := 0
var _last_adv_frame := -1
var _visual: Label
var _speaker: Label
var _text: Label
var _diff_row: HBoxContainer
var _hint: Label

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP

	# 標題背景(批B:title_valley 像素版)+ 壓暗層保文字可讀
	if ResourceLoader.exists("res://assets/bg/title_valley.png"):
		var bgt := TextureRect.new()
		bgt.texture = load("res://assets/bg/title_valley.png")
		bgt.set_anchors_preset(Control.PRESET_FULL_RECT)
		bgt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bgt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bgt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bgt)
		var dim := ColorRect.new()
		dim.color = Color(0.05, 0.04, 0.10, 0.45)
		dim.set_anchors_preset(Control.PRESET_FULL_RECT)
		dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(dim)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	add_child(margin)

	var root := VBoxContainer.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_theme_constant_override("separation", 16)
	margin.add_child(root)

	var top := HBoxContainer.new()
	root.add_child(top)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(spacer)
	var skip := Button.new()
	skip.text = "跳過 ▸"
	skip.add_theme_font_size_override("font_size", 24)
	skip.custom_minimum_size = Vector2(140, 60)
	skip.pressed.connect(func() -> void: intro_finished.emit(false))
	top.add_child(skip)

	_visual = Label.new()
	_visual.add_theme_font_size_override("font_size", 130)
	_visual.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_visual.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_visual.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_visual)

	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(panel)
	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 20)
	panel.add_child(pad)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 12)
	pad.add_child(box)
	_speaker = Label.new()
	_speaker.add_theme_font_size_override("font_size", 26)
	_speaker.add_theme_color_override("font_color", Color("d9b285"))
	box.add_child(_speaker)
	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_font_size_override("font_size", 30)
	_text.custom_minimum_size = Vector2(0, 170)
	box.add_child(_text)

	# 難度選擇列(只在 choice 拍顯示)
	_diff_row = HBoxContainer.new()
	_diff_row.add_theme_constant_override("separation", 12)
	_diff_row.visible = false
	root.add_child(_diff_row)
	for d in GameState.DIFFICULTIES:
		var b := Button.new()
		b.text = String(d["name"])
		b.custom_minimum_size = Vector2(0, 84)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 28)
		b.pressed.connect(_on_diff_picked.bind(String(d["id"])))
		_diff_row.add_child(b)

	_hint = Label.new()
	_hint.text = "▸ 點擊繼續"
	_hint.add_theme_font_size_override("font_size", 20)
	_hint.add_theme_color_override("font_color", Color("9d93b8"))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_hint)

	_show_beat()

func _on_diff_picked(id: String) -> void:
	GameState.difficulty = id
	GameState.save()
	_next()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		_advance()
	elif event is InputEventMouseButton and event.pressed:
		_advance()

func _advance() -> void:
	# emulate_touch_from_mouse 會讓滑鼠+觸控各送一次,同幀只吃一次
	var f := int(Engine.get_process_frames())
	if f == _last_adv_frame:
		return
	_last_adv_frame = f
	if bool(BEATS[_idx].get("choice", false)):
		return   # 選擇拍:必須按難度按鈕
	_next()

func _next() -> void:
	_idx += 1
	if _idx >= BEATS.size():
		intro_finished.emit(true)
	else:
		_show_beat()

func _show_beat() -> void:
	var b: Dictionary = BEATS[_idx]
	_visual.text = String(b["visual"])
	var who := String(b["who"])
	_speaker.text = who
	_text.text = String(b["text"])
	var choosing := bool(b.get("choice", false))
	_diff_row.visible = choosing
	_hint.text = "▾ 選一個難度" if choosing else "▸ 點擊繼續"
