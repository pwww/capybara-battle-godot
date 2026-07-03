extends Control
## DeckScreen ── 單字本 + 出戰卡組(米紙印刷風重設計)
## 卡列:韓文+羅馬音 | 字義 | 星級豆 | 被搶徽章;點列切換入組。
## 篩選:全部 / 只看被搶;排序:低星優先 / 高星優先。
## 可從村莊或地圖進入(from_map 決定返回文案;訊號同一支)。

signal back_to_village

const DECK_MIN := 15
const DECK_MAX := 30

var from_map := false              # 由 main 設定:地圖進入 → 返回地圖

var _selected: Dictionary = {}     # id -> true
var _count_label: Label
var _save_btn: Button
var _rows: Dictionary = {}         # id -> grid 卡格 Button
var _checks: Dictionary = {}       # id -> 勾選指示 Label
var _row_data: Dictionary = {}     # id -> card dict
var _list: GridContainer
var _deck_row: HBoxContainer       # 置頂出戰卡列
var _filter_stolen := false
var _sort_desc := false
var _filter_btn: Button
var _sort_btn: Button

func _ready() -> void:
	for id in GameState.deck_config:
		_selected[String(id)] = true

	# 米紙底
	var bg := ColorRect.new()
	bg.color = UiIcons.PAPER
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)

	# ── 標題列:返回 + 標題 + 張數徽章 ──
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	root.add_child(top)
	var back := Button.new()
	back.text = "← 回地圖" if from_map else "← 回村"
	back.add_theme_font_size_override("font_size", 22)
	back.custom_minimum_size = Vector2(136, 58)
	UiIcons.paper_button(back)
	back.pressed.connect(func() -> void: back_to_village.emit())
	top.add_child(back)
	var title := Label.new()
	title.text = "單字本・出戰卡組"
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", UiIcons.INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(title)
	_count_label = Label.new()
	_count_label.add_theme_font_size_override("font_size", 26)
	_count_label.custom_minimum_size = Vector2(136, 0)
	_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top.add_child(_count_label)

	# ── 規則 + SRS 提示(小字,不搶戲)──
	var hint := Label.new()
	hint.text = "自選 %d–%d 張出戰;0 張 = 整副。小於 20 張:輪轉快但單卡攻擊 −10%%。被霧搶過的卡建議優先編入。" \
		% [DECK_MIN, DECK_MAX]
	hint.add_theme_font_size_override("font_size", 16)
	hint.add_theme_color_override("font_color", UiIcons.INK_SOFT)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(hint)

	# ── 篩選/排序列 ──
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 8)
	chips.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(chips)
	_filter_btn = _chip("只看被搶")
	_filter_btn.icon = UiIcons.tex("fog")
	_filter_btn.toggled.connect(func(on: bool) -> void:
		_filter_stolen = on
		_rebuild_list())
	chips.add_child(_filter_btn)
	_sort_btn = _chip("星級:低 → 高")
	_sort_btn.icon = UiIcons.tex("star")
	_sort_btn.toggled.connect(func(on: bool) -> void:
		_sort_desc = on
		_sort_btn.text = "星級:高 → 低" if on else "星級:低 → 高"
		_rebuild_list())
	chips.add_child(_sort_btn)

	# ── 置頂:出戰卡組(橫向捲動,點擊移出)──
	var deck_lbl := Label.new()
	deck_lbl.text = "出戰卡組(點擊移出)"
	deck_lbl.add_theme_font_size_override("font_size", 16)
	deck_lbl.add_theme_color_override("font_color", UiIcons.ORANGE)
	root.add_child(deck_lbl)
	var dscroll := ScrollContainer.new()
	dscroll.custom_minimum_size = Vector2(0, 96)
	dscroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(dscroll)
	_deck_row = HBoxContainer.new()
	_deck_row.add_theme_constant_override("separation", 6)
	dscroll.add_child(_deck_row)

	# ── 全卡 grid(3 欄,點擊選/取消)──
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	_list = GridContainer.new()
	_list.columns = 3
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("h_separation", 6)
	_list.add_theme_constant_override("v_separation", 6)
	scroll.add_child(_list)
	_rebuild_list()

	# ── 底部固定列:技能欄 + 操作 ──
	var skills := Label.new()
	var skill_name := "怒擊 ×3"
	var cls: Dictionary = GameState.current_class()
	if not cls.is_empty():
		skill_name = String(cls["skill_name"])
	skills.text = "技能欄:● %s ・ ○ ・ ○(擴充預留)" % skill_name
	skills.add_theme_font_size_override("font_size", 18)
	skills.add_theme_color_override("font_color", UiIcons.INK_SOFT)
	skills.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(skills)

	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 12)
	root.add_child(bottom)
	var clear := Button.new()
	clear.text = "用整副(清空)"
	clear.add_theme_font_size_override("font_size", 24)
	clear.custom_minimum_size = Vector2(0, 72)
	clear.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiIcons.paper_button(clear)
	clear.pressed.connect(_on_clear)
	bottom.add_child(clear)
	_save_btn = Button.new()
	_save_btn.add_theme_font_size_override("font_size", 24)
	_save_btn.custom_minimum_size = Vector2(0, 72)
	_save_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_save_btn.size_flags_stretch_ratio = 1.4
	UiIcons.paper_button(_save_btn)
	_save_btn.add_theme_color_override("font_color", UiIcons.ORANGE)
	_save_btn.pressed.connect(_on_save)
	bottom.add_child(_save_btn)

	_refresh()

func _chip(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(0, 52)
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_constant_override("icon_max_width", 22)
	UiIcons.paper_button(b)
	return b

# ── 清單建構 ──

func _rebuild_list() -> void:
	for c in _list.get_children():
		c.queue_free()
	_rows.clear()
	_checks.clear()
	for c in VocabDB.cards:
		_row_data[String(c["id"])] = c   # 全卡索引(置頂列需要,不受篩選影響)
	var cards: Array = VocabDB.cards.duplicate()
	if _filter_stolen:
		cards = cards.filter(func(c) -> bool:
			return GameState.stolen_history.has(String(c["id"])))
	cards.sort_custom(_sort_cards)
	for c in cards:
		_list.add_child(_make_row(c))
	_rebuild_deck_row()
	if cards.is_empty():
		var empty := Label.new()
		empty.text = "(沒有符合的卡片)"
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.add_theme_color_override("font_color", UiIcons.INK_SOFT)
		empty.add_theme_font_size_override("font_size", 20)
		_list.add_child(empty)

## 被搶優先,其次星級(方向可切)
func _sort_cards(a: Dictionary, b: Dictionary) -> bool:
	var sa: bool = GameState.stolen_history.has(a["id"])
	var sb: bool = GameState.stolen_history.has(b["id"])
	if sa != sb:
		return sa
	var qa := GameState.star_of(String(a["id"]))
	var qb := GameState.star_of(String(b["id"]))
	return qa > qb if _sort_desc else qa < qb

## 全卡 grid 卡格(緊湊直式:韓文/字義/星級,右上角勾選+霧記)
func _make_row(c: Dictionary) -> Button:
	var id := String(c["id"])
	var b := Button.new()
	b.toggle_mode = true
	b.set_pressed_no_signal(_selected.has(id))
	b.custom_minimum_size = Vector2(0, 118)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.toggled.connect(_on_row_toggled.bind(id))
	_apply_row_style(b, _selected.has(id))

	var pad := MarginContainer.new()
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, 8)
	pad.add_theme_constant_override("margin_top", 4)
	pad.add_theme_constant_override("margin_bottom", 4)
	b.add_child(pad)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 1)
	pad.add_child(col)

	var word := Label.new()
	word.text = String(c["w"])
	word.add_theme_font_size_override("font_size", 26)
	word.add_theme_color_override("font_color", UiIcons.INK)
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	word.clip_text = true
	col.add_child(word)
	var meaning := Label.new()
	meaning.text = String(c["m"])
	meaning.add_theme_font_size_override("font_size", 15)
	meaning.add_theme_color_override("font_color", UiIcons.INK_SOFT)
	meaning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	meaning.clip_text = true
	col.add_child(meaning)
	var n := GameState.star_of(id)
	var stars := Label.new()
	stars.text = "★".repeat(n) + "✩".repeat(5 - n) \
		+ ("  〜" if GameState.stolen_history.has(id) else "")
	stars.add_theme_font_size_override("font_size", 14)
	stars.add_theme_color_override("font_color",
		UiIcons.ORANGE if n > 0 else Color(UiIcons.INK_SOFT.r, UiIcons.INK_SOFT.g, UiIcons.INK_SOFT.b, 0.7))
	stars.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(stars)

	# 勾選記號(右上角)
	var check := Label.new()
	check.add_theme_font_size_override("font_size", 20)
	check.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	check.offset_left = -30
	check.offset_top = 2
	check.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(check)
	_checks[id] = check

	_rows[id] = b
	_update_row_visual(b, id)
	return b

## 置頂出戰列:小卡 chip,點擊移出
func _rebuild_deck_row() -> void:
	for c in _deck_row.get_children():
		c.queue_free()
	if _selected.is_empty():
		var empty := Label.new()
		empty.text = "(尚未選卡 ── 整副出戰)"
		empty.add_theme_font_size_override("font_size", 16)
		empty.add_theme_color_override("font_color", UiIcons.INK_SOFT)
		empty.custom_minimum_size = Vector2(0, 84)
		empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_deck_row.add_child(empty)
		return
	for id in _selected:
		var c: Dictionary = _row_data.get(String(id), {})
		if c.is_empty():
			continue
		var chip := Button.new()
		chip.custom_minimum_size = Vector2(112, 84)
		chip.text = "%s\n✕" % String(c["w"])
		chip.add_theme_font_size_override("font_size", 18)
		UiIcons.paper_button(chip)
		chip.add_theme_color_override("font_color", UiIcons.ORANGE)
		var cid := String(id)
		chip.pressed.connect(func() -> void:
			_selected.erase(cid)
			if _rows.has(cid):
				_rows[cid].set_pressed_no_signal(false)
				_update_row_visual(_rows[cid], cid)
			_rebuild_deck_row()
			_refresh())
		_deck_row.add_child(chip)

## 列樣式:白紙格 + 墨框;入組 = 橘框 + 暖底
func _apply_row_style(b: Button, on: bool) -> void:
	for state in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1.0, 0.98, 0.92, 1.0) if not on else Color(1.0, 0.93, 0.80, 1.0)
		if state == "hover":
			sb.bg_color = sb.bg_color.darkened(0.03)
		sb.border_color = UiIcons.ORANGE if on else Color(UiIcons.INK.r, UiIcons.INK.g, UiIcons.INK.b, 0.45)
		sb.set_border_width_all(3 if on else 2)
		sb.set_corner_radius_all(4)
		b.add_theme_stylebox_override(state, sb)

func _update_row_visual(b: Button, id: String) -> void:
	var on := _selected.has(id)
	_apply_row_style(b, on)
	if _checks.has(id):
		var check: Label = _checks[id]
		check.text = "✔" if on else ""
		check.add_theme_color_override("font_color", UiIcons.ORANGE)

func _on_row_toggled(pressed: bool, id: String) -> void:
	if pressed:
		if _selected.size() >= DECK_MAX:
			_rows[id].set_pressed_no_signal(false)
			return
		_selected[id] = true
		AudioManager.play_sfx("flip")
	else:
		_selected.erase(id)
	if _rows.has(id):
		_update_row_visual(_rows[id], id)
	_rebuild_deck_row()
	_refresh()

func _refresh() -> void:
	var n := _selected.size()
	_count_label.text = "%d/%d" % [n, DECK_MAX]
	_count_label.add_theme_color_override("font_color",
		UiIcons.ORANGE if n > 0 else UiIcons.INK_SOFT)
	var ok := n == 0 or (n >= DECK_MIN and n <= DECK_MAX)
	_save_btn.disabled = not ok
	if n == 0:
		_save_btn.text = "儲存(整副出戰)"
	elif ok:
		_save_btn.text = "儲存卡組(%d 張)" % n
	else:
		_save_btn.text = "還差 %d 張" % (DECK_MIN - n)

func _on_clear() -> void:
	_selected.clear()
	for id in _rows:
		_rows[id].set_pressed_no_signal(false)
		_update_row_visual(_rows[id], String(id))
	_rebuild_deck_row()
	_refresh()

func _on_save() -> void:
	GameState.deck_config = _selected.keys()
	GameState.save()
	back_to_village.emit()
