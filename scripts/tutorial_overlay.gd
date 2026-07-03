extends Control
## TutorialOverlay ── 村長戰鬥教學(GAME_CONTEXT.md 3.3)
## 疊在 battle 場景上,監聽 tutorial_event 逐步說明。
## 顯示對話時暫停整棵樹(自身 PROCESS_MODE_ALWAYS 保持可點)。

const ELDER := "村長"

var battle: Control
var _seen: Dictionary = {}
var _listening := false
var _queue: Array = []

var _dim: ColorRect
var _panel: PanelContainer
var _speaker: Label
var _msg: Label
var _buttons: HBoxContainer
var _ask_toggle: CheckButton

func _init(b: Control) -> void:
	battle = b

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_ui()
	battle.tutorial_event.connect(_on_event)
	if GameState.tutorial_done:
		if GameState.tutorial_ask_off:
			queue_free()   # 玩家勾過「不再顯示」
		else:
			_ask_replay()
	else:
		_start_tutorial()

func _exit_tree() -> void:
	# 保險:若顯示中被整個場景換掉,別讓遊戲卡在暫停
	if _panel != null and _panel.visible:
		get_tree().paused = false

# ── UI ──

func _build_ui() -> void:
	_dim = ColorRect.new()
	_dim.color = Color(0, 0, 0, 0.55)
	_dim.visible = false
	add_child(_dim)

	_panel = PanelContainer.new()
	_panel.visible = false
	add_child(_panel)

	var pad := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 20)
	_panel.add_child(pad)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	pad.add_child(box)

	_speaker = Label.new()
	_speaker.add_theme_font_size_override("font_size", 26)
	_speaker.add_theme_color_override("font_color", Color("d9b285"))
	box.add_child(_speaker)

	_msg = Label.new()
	_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_msg.add_theme_font_size_override("font_size", 30)
	_msg.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_msg)

	_ask_toggle = CheckButton.new()
	_ask_toggle.text = "之後不再顯示這個詢問"
	_ask_toggle.add_theme_font_size_override("font_size", 24)
	_ask_toggle.visible = false
	box.add_child(_ask_toggle)

	_buttons = HBoxContainer.new()
	_buttons.add_theme_constant_override("separation", 14)
	box.add_child(_buttons)

## 直接以戰鬥畫面實際尺寸定位(動態加入的節點錨點不可靠)
func _fit() -> void:
	var target: Vector2 = battle.size
	position = Vector2.ZERO
	size = target
	_dim.position = Vector2.ZERO
	_dim.size = target
	var h := 400.0
	_panel.position = Vector2(24.0, target.y - h - 24.0)
	_panel.size = Vector2(target.x - 48.0, h)

func _show_panel(text: String, buttons: Array) -> void:
	_fit()
	get_tree().paused = true
	_ask_toggle.visible = false   # 只有詢問面板開啟
	_speaker.text = ELDER
	_msg.text = text
	for c in _buttons.get_children():
		c.queue_free()
	for bdef in buttons:
		var b := Button.new()
		b.text = String(bdef["text"])
		b.custom_minimum_size = Vector2(0, 80)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 28)
		b.pressed.connect(bdef["cb"])
		_buttons.add_child(b)
	_dim.visible = true
	_panel.visible = true

func _close() -> void:
	_dim.visible = false
	_panel.visible = false
	get_tree().paused = false

func _next_in_queue() -> void:
	if _queue.is_empty():
		_close()
	else:
		var t: String = _queue.pop_front()
		_show_panel(t, [{"text": "知道了", "cb": _next_in_queue}])

func _say(pages: Array) -> void:
	_queue = pages.duplicate()
	_next_in_queue()

# ── 流程 ──

func _start_tutorial() -> void:
	_listening = true
	GameState.tutorial_done = true   # 之後改為詢問制
	GameState.save()
	_say([
		"歡迎,旅人!我是村長。\n那隻遺忘怪身上,有我們被偷走的單字卡……拜託你了!",
		"規則很簡單:看卡片上的韓文,\n從下面選出正確的意思──答對,就是攻擊!",
		"答得越快,『記得』的光越強,傷害越高。\n連續答對還有連擊加成。上吧!",
	])

func _ask_replay() -> void:
	_listening = false
	_show_panel("旅人,出發前要重看一次教學嗎?", [
		{"text": "重看教學", "cb": _on_replay_yes},
		{"text": "直接開戰", "cb": _on_replay_no},
	])
	_ask_toggle.button_pressed = false
	_ask_toggle.visible = true

func _apply_ask_toggle() -> void:
	if _ask_toggle.button_pressed:
		GameState.tutorial_ask_off = true
		GameState.save()

func _on_replay_yes() -> void:
	_apply_ask_toggle()
	_listening = true
	_say([
		"看卡片上的韓文,選出正確意思就是攻擊。\n越快答對傷害越高,連擊有加成!",
		"答錯卡片會被霧搶走;對方回合搶先答對,\n可以反擊、還能把卡奪回來。MP 滿了記得放技能!",
	])

func _on_replay_no() -> void:
	_apply_ask_toggle()
	_close()
	queue_free()

# ── 戰鬥事件 ──

func _on_event(ev: String) -> void:
	if not _listening or _seen.has(ev):
		return
	_seen[ev] = true
	match ev:
		"first_correct":
			_say(["漂亮!你的『記得』化成光,打中牠了!\n保持節奏,連擊會讓光越來越強。"])
		"first_wrong":
			_say(["啊呀……答錯的瞬間,那張卡被霧吞走了。\n別慌──等對方回合搶先答對,就能把卡奪回來!"])
		"enemy_turn":
			_say(["換對方出卡了!引信燒完牠就會攻擊──\n搶在那之前選出正確意思,能反擊、還能淨化被搶的卡!"])
		"skill_ready":
			_say(["MP 集滿了!按左下角的技能鈕,\n發動你的水豚絕招吧!"])
