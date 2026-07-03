extends Control
## ResultScreen ── 結算與複習

signal play_again
signal back_to_select

func _ready() -> void:
	var data: Dictionary = GameState.last_match
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	margin.add_child(root)

	var title := Label.new()
	title.text = "勝利!" if data.get("win", false) else "惜敗⋯"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 60)
	title.add_theme_color_override("font_color",
		Color("ffb85c") if data.get("win", false) else Color("9d93b8"))
	root.add_child(title)

	var sub := Label.new()
	sub.text = "%s ・ 本局接觸 %d 個單字" % [data.get("reason", ""), data.get("words_seen", 0)]
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_color_override("font_color", Color("9d93b8"))
	root.add_child(sub)

	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 12)
	for pair in [
		["答對率", "%d%%" % int(round(data.get("accuracy", 0.0)))],
		["平均反應", "%.1fs" % data.get("avg_rt", 0.0)],
		["最高連擊", str(data.get("max_combo", 0))],
	]:
		var box := VBoxContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := Label.new()
		v.text = pair[1]
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_theme_font_size_override("font_size", 38)
		v.add_theme_color_override("font_color", Color("ffb85c"))
		box.add_child(v)
		var k := Label.new()
		k.text = pair[0]
		k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		k.add_theme_color_override("font_color", Color("9d93b8"))
		box.add_child(k)
		stats.add_child(box)
	root.add_child(stats)

	var review_title := Label.new()
	review_title.text = "本局答錯的單字"
	review_title.add_theme_color_override("font_color", Color("d9b285"))
	root.add_child(review_title)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	root.add_child(scroll)

	var wrongs: Array = data.get("wrong_words", [])
	if wrongs.is_empty():
		var perfect := Label.new()
		perfect.text = "★ 全部答對!水豚為你驕傲 ★"
		perfect.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		perfect.add_theme_color_override("font_color", Color("7ee08a"))
		list.add_child(perfect)
	else:
		for entry in wrongs:
			var card: Dictionary = entry["card"]
			var row := Label.new()
			var tag := "已奪回" if entry["recovered"] else "仍在對手手上"
			row.text = "%s (%s) ── %s 〔%s〕" % [card["w"], card["r"], card["m"], tag]
			row.add_theme_font_size_override("font_size", 26)
			# 正式版掛載點:點擊播 card["audio"] 例句音檔
			list.add_child(row)

	var again := Button.new()
	again.text = "再來一局"
	again.custom_minimum_size = Vector2(0, 90)
	again.add_theme_font_size_override("font_size", 30)
	again.pressed.connect(func() -> void: play_again.emit())
	root.add_child(again)

	var back := Button.new()
	back.text = "回地圖"
	back.custom_minimum_size = Vector2(0, 70)
	back.pressed.connect(func() -> void: back_to_select.emit())
	root.add_child(back)
