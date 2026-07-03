extends Control
## BattleController ── 核心戰鬥場景(程式建 UI;正式版抽成 battle.tscn + 美術)
## 機制完整移植自 HTML 原型:
##   我方回合(10/15s)連續答題攻擊;答錯卡片被搶 + 被反擊
##   對方回合 10s 連續出卡,每卡 2.5–4s 引信,搶答成功反擊/奪回
##   攻擊演出期間所有計時凍結(anim_lock)
##   回合時間到 = 單純換邊

signal battle_over(data: Dictionary)
signal tutorial_event(ev: String)

const TutorialOverlay := preload("res://scripts/tutorial_overlay.gd")

const BG_BATTLE := "res://assets/bg/battle_stage.png"
const BG_BATTLE_FALLBACK := "res://assets/bg/battle_plains.png"
const SPRITE_PLAYER_BACK := "res://assets/characters/warrior_back.png"
const SPRITE_PLAYER_ATTACK := "res://assets/characters/warrior_attack.png"
const SPRITE_PLAYER_HURT := "res://assets/characters/warrior_hurt.png"
const SPRITE_ENEMY_DEFAULT := "res://assets/enemies/boss_kimchi_lord.png"
const CARD_FRONT := "res://assets/ui/card_front.png"
const CARD_FRAME := "res://assets/ui/card_frame.png"   # 純框版(無內容,九宮格安全)
const CARD_BACK := "res://assets/ui/card_back.png"
const BTN_FRAME := "res://assets/ui/button_frame.png"

enum Phase { IDLE, PLAYER_TURN, ENEMY_TURN, OVER }

const MATCH_TIME := 180.0
const ENEMY_TURN_TIME := 10.0
const FUSE_MIN := 2.5
const FUSE_MAX := 4.0

var cls: Dictionary
var monster: Dictionary = {}        # 地圖傳入的怪物資料(空 = 預設泡菜魔王)
var phase: int = Phase.IDLE
var anim_lock := false

var player_hp := 100.0
var enemy_hp := 100.0
var enemy_max_hp := 100.0
var fuse_scale := 1.0               # 引信難度(怪物資料,<1 = 更快更難)
var deck_atk_mult := 1.0            # 小 Deck 攻擊懲罰(3.6)
var p_atk_mult := 1.0               # 難度:玩家攻擊
var e_atk_mult := 1.0               # 難度 × 怪物:對手攻擊
var mp := 0.0
var combo := 0
var max_combo := 0
var skill_armed := false
var dodge := false
var last_theme := ""
## 六軸屬性種子(GameState.axis_seeds)+ 新職業技能狀態
var player_max_hp := 100.0
var skill_mult := 1.0               # voice:技能傷害
var mp_mult := 1.0                  # culture:MP 獲得
var encore_armed := false           # 詩人:答錯保護
var seal_turns := 0                 # 武僧:禪定封印(敵人跳過回合數)
var cheer_left := 0                 # 偶像:MP ×2 剩餘次數
var heals_used := 0                 # C1:本場吃橘子次數(上限 2)
var heal_btn: Button                # C1:閃動補血鈕
var item_btn: Button                # D2:泡菜炸彈
var _rage_fx: Control               # C5:背水一戰紅暈

var match_left := MATCH_TIME
var _match_tick := 0.0
var turn_left := 0.0
var turn_total := 1.0
var fuse_active := false
var fuse_left := 0.0
var fuse_total := 1.0

var deck: Array = []
var deck_idx := 0
var enemy_deck: Array = []          # [{card, stolen}]
var current_card: Dictionary = {}
var enemy_pick: Dictionary = {}
var answer_t0 := 0

var answers: Array = []             # [{id, correct, rt}]
var wrong_words: Dictionary = {}    # id -> {card, recovered}

var director: AttackDirector
var _card_textured := false
var _fly_card: TextureRect
var _player_poses: Dictionary = {}

var _player_anim: AnimatedSprite2D = null   # 批E sheet(idle=back/attack/hurt)

func set_player_pose(pose: String) -> void:
	if _player_anim != null:
		if _player_anim.sprite_frames.has_animation(pose):
			_player_anim.play(pose)
		return
	if player_avatar is TextureRect and _player_poses.has(pose):
		(player_avatar as TextureRect).texture = _player_poses[pose]

# ── UI 節點
var player_avatar: Control
var enemy_avatar: Control
var _arena: Control                 # 戰鬥舞台(寶可夢式橫向分區)
var match_label: Label
var deck_label: Label
var stolen_label: Label
var player_hp_bar: ProgressBar
var enemy_hp_bar: ProgressBar
var mp_bar: ProgressBar
var enemy_name_label: Label
var player_name_label: Label
var turn_banner: Label
var turn_bar: ProgressBar
var card_panel: PanelContainer
var card_word: Label
var card_rom: Label
var card_meta: Label
var card_fuse: ProgressBar
var opt_grid: GridContainer
var skill_btn: Button
var combo_label: Label
var toast_label: Label

func _ready() -> void:
	cls = GameState.selected_class
	director = AttackDirector.new(self)
	add_child(director)
	var theme := ""
	if not monster.is_empty():
		enemy_max_hp = float(monster.get("hp", 100.0))
		enemy_hp = enemy_max_hp
		theme = String(monster.get("theme", ""))
	# 難度三軸(GameState.DIFFICULTIES)× 怪物個體值
	var diff: Dictionary = GameState.diff()
	p_atk_mult = float(diff["p_atk"])
	e_atk_mult = float(diff["e_atk"]) * float(monster.get("atk", 1.0))
	fuse_scale = float(monster.get("fuse", 1.0)) * float(diff["fuse"])
	# 六軸 → 屬性種子(挑戰=攻擊、開口=技能、文化=MP、持恆=HP)
	var seeds: Dictionary = GameState.axis_seeds()
	p_atk_mult *= float(seeds["atk_mult"])
	skill_mult = float(seeds["skill_mult"])
	mp_mult = float(seeds["mp_mult"])
	player_max_hp = float(seeds["max_hp"])
	player_hp = player_max_hp
	# 玩家卡組:deck 配置優先;否則用區域主題池(無主題 = 整副)
	if GameState.deck_config.is_empty():
		deck = VocabDB.deck_for_theme(theme)
	else:
		deck = VocabDB.cards_by_ids(GameState.deck_config)
		if GameState.deck_config.size() < 20:
			deck_atk_mult = 0.9   # 小 Deck:輪轉快但單卡 −10%(3.6)
	# 對方卡池維持純區域主題(怪物攜帶該區被偷走的卡),不補滿
	var pool := VocabDB.deck_for_theme(theme, 8)
	for i in range(min(8, pool.size())):
		enemy_deck.append({"card": pool[i], "stolen": false})
	_build_ui()
	_setup_audio()
	add_child(TutorialOverlay.new(self))
	_update_hud()
	phase = Phase.IDLE
	_toast("▶ 對戰開始!", 0.9)
	await get_tree().create_timer(1.0).timeout
	_start_player_turn()

# ─────────────────────────── UI 建構 ───────────────────────────

func _make_bar(color: Color, h: float) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(0, h)
	pb.max_value = 100.0
	pb.value = 100.0
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.set_corner_radius_all(8)
	pb.add_theme_stylebox_override("fill", fill)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.35)
	bg.set_corner_radius_all(8)
	pb.add_theme_stylebox_override("background", bg)
	return pb

## 建立玩家立繪(依目前職業×形態;有 sheet 用動畫,否則靜態圖)
## 抽成獨立函式供車輪戰(C3)換角重建
func _create_player_avatar() -> Control:
	_player_anim = null
	_player_poses.clear()
	var p_back := GameState.capy_sprite(
		String(cls.get("id", "knight")), maxi(GameState.evo_stage(), 0))
	if not ResourceLoader.exists(p_back):
		p_back = SPRITE_PLAYER_BACK   # 後備:舊手繪戰士
	var sheet := "res://assets/characters/pixel/sheets/capy_s%d_%s_battle.png" % [
		maxi(GameState.evo_stage(), 0), String(cls.get("id", ""))]
	var av: Control
	if ResourceLoader.exists(sheet):
		av = _make_animated_avatar(sheet, 210.0)
	else:
		av = _make_avatar(p_back, cls["color"], 210.0)
		for entry in [["back", p_back], ["attack", p_back], ["hurt", p_back]]:
			if ResourceLoader.exists(String(entry[1])):
				_player_poses[entry[0]] = load(String(entry[1]))
	av.anchor_top = 1.0
	av.anchor_bottom = 1.0
	av.offset_left = 26
	av.offset_right = 236
	av.offset_top = -276
	av.offset_bottom = -66
	return av

## 戰鬥動畫立繪(批E sheet:8 幀橫條 = idle2 + attack4 + hurt2)
func _make_animated_avatar(sheet_path: String, px: float) -> Control:
	var tex: Texture2D = load(sheet_path)
	var fw := tex.get_width() / 8
	var fh := tex.get_height()
	var frames := SpriteFrames.new()
	var defs := [["back", [0, 1], 2.2, true], ["attack", [2, 3, 4, 5], 9.0, false],
		["hurt", [6, 7], 7.0, false]]
	for d in defs:
		var anim := String(d[0])
		if anim != "back":
			frames.add_animation(anim)
		else:
			frames.rename_animation("default", anim)
		frames.set_animation_speed(anim, float(d[2]))
		frames.set_animation_loop(anim, bool(d[3]))
		for idx in d[1]:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(int(idx) * fw, 0, fw, fh)
			frames.add_frame(anim, at)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(px, px)
	_player_anim = AnimatedSprite2D.new()
	_player_anim.sprite_frames = frames
	_player_anim.centered = true
	var sc := px / float(fh)
	_player_anim.scale = Vector2(sc, sc)
	_player_anim.position = Vector2(px / 2.0, px - fh * sc / 2.0)
	_player_anim.animation_finished.connect(func() -> void:
		if _player_anim.animation != "back":
			_player_anim.play("back"))
	_player_anim.play("back")
	holder.add_child(_player_anim)
	return holder

## 立繪:有素材用 TextureRect,沒素材退回色塊
func _make_avatar(tex_path: String, fallback: Color, px: float) -> Control:
	if ResourceLoader.exists(tex_path):
		var av := TextureRect.new()
		av.custom_minimum_size = Vector2(px, px)
		av.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		av.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		av.texture = load(tex_path)
		return av
	var c := ColorRect.new()
	c.color = fallback
	c.custom_minimum_size = Vector2(px, px)
	return c

# ── 音效 / BGM ──

func _setup_audio() -> void:
	AudioManager.play_music("res://audio/bgm/battle.mp3")

func _play_sfx(k: String) -> void:
	AudioManager.play_sfx(k)

## 米紙按鈕樣式(批D 通用框;米底 → 深棕墨字)
func _apply_wood_style(b: Button) -> void:
	if not ResourceLoader.exists(BTN_FRAME):
		return
	var tex: Texture2D = load(BTN_FRAME)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var sbt := StyleBoxTexture.new()
		sbt.texture = tex
		sbt.texture_margin_left = 24.0
		sbt.texture_margin_right = 24.0
		sbt.texture_margin_top = 24.0
		sbt.texture_margin_bottom = 24.0
		if state == "pressed":
			sbt.modulate_color = Color(0.82, 0.78, 0.70)
		elif state == "disabled":
			sbt.modulate_color = Color(0.62, 0.60, 0.55)
		b.add_theme_stylebox_override(state, sbt)
	var ink := Color("4a3b2a")
	b.add_theme_color_override("font_color", ink)
	b.add_theme_color_override("font_hover_color", Color("2e2317"))
	b.add_theme_color_override("font_pressed_color", Color("2e2317"))
	b.add_theme_color_override("font_focus_color", ink)
	b.add_theme_color_override("font_disabled_color", Color(0.29, 0.23, 0.16, 0.55))

func _build_ui() -> void:
	# ── 寶可夢式分區:上=戰鬥舞台(橫式,絕對定位)/ 下=獨立操作區 ──
	var vroot := VBoxContainer.new()
	vroot.set_anchors_preset(Control.PRESET_FULL_RECT)
	vroot.add_theme_constant_override("separation", 0)
	add_child(vroot)

	# ═ 戰鬥舞台 ═
	var stage := PanelContainer.new()
	stage.custom_minimum_size = Vector2(0, 500)
	stage.clip_contents = true
	var sstyle := StyleBoxFlat.new()
	sstyle.bg_color = Color("241f38")
	sstyle.border_color = Color("4a3b2a")
	sstyle.border_width_bottom = 4
	stage.add_theme_stylebox_override("panel", sstyle)
	vroot.add_child(stage)
	_arena = Control.new()
	stage.add_child(_arena)
	var bg_path := BG_BATTLE if ResourceLoader.exists(BG_BATTLE) else BG_BATTLE_FALLBACK
	if ResourceLoader.exists(bg_path):
		var bgt := TextureRect.new()
		bgt.texture = load(bg_path)
		bgt.set_anchors_preset(Control.PRESET_FULL_RECT)
		bgt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bgt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bgt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_arena.add_child(bgt)

	# ═ 操作區(獨立、靠下好按)═
	var margin := MarginContainer.new()
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	vroot.add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)

	# 頂部 HUD
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	match_label = Label.new()
	match_label.text = "3:00"
	match_label.add_theme_font_size_override("font_size", 38)
	match_label.add_theme_color_override("font_color", Color("ffb85c"))
	top.add_child(match_label)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)
	deck_label = Label.new()
	deck_label.add_theme_font_size_override("font_size", 24)
	top.add_child(deck_label)
	stolen_label = Label.new()
	stolen_label.add_theme_font_size_override("font_size", 24)
	stolen_label.add_theme_color_override("font_color", Color("9b6fd4"))
	top.add_child(stolen_label)
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 14
	top.offset_right = -14
	top.offset_top = 6
	top.offset_bottom = 54
	_arena.add_child(top)

	# 敵方(舞台右上)+ 資訊框(舞台左上,寶可夢式)
	var ebox := PanelContainer.new()
	ebox.offset_left = 16
	ebox.offset_right = 356
	ebox.offset_top = 62
	ebox.offset_bottom = 148
	var ebars := VBoxContainer.new()
	ebars.add_theme_constant_override("separation", 6)
	enemy_name_label = Label.new()
	enemy_name_label.text = String(monster.get("name", "泡菜魔王"))
	enemy_name_label.add_theme_font_size_override("font_size", 24)
	ebars.add_child(enemy_name_label)
	enemy_hp_bar = _make_bar(Color("ff6b6b"), 20)
	enemy_hp_bar.max_value = enemy_max_hp
	enemy_hp_bar.value = enemy_hp
	ebars.add_child(enemy_hp_bar)
	ebox.add_child(ebars)
	_arena.add_child(ebox)
	enemy_avatar = _make_avatar(
		String(monster.get("sprite", SPRITE_ENEMY_DEFAULT)),
		monster.get("color", Color("5a4668")), 180.0)
	enemy_avatar.anchor_left = 1.0
	enemy_avatar.anchor_right = 1.0
	enemy_avatar.offset_left = -224
	enemy_avatar.offset_right = -44
	enemy_avatar.offset_top = 108
	enemy_avatar.offset_bottom = 288
	_arena.add_child(enemy_avatar)

	# 舞台底部訊息列(寶可夢對話框)
	var msg := PanelContainer.new()
	msg.anchor_left = 0.0
	msg.anchor_right = 1.0
	msg.anchor_top = 1.0
	msg.anchor_bottom = 1.0
	msg.offset_left = 10
	msg.offset_right = -10
	msg.offset_top = -58
	msg.offset_bottom = -8
	turn_banner = Label.new()
	turn_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	turn_banner.text = "準備⋯"
	turn_banner.add_theme_font_size_override("font_size", 24)
	msg.add_child(turn_banner)
	_arena.add_child(msg)

	# 操作區頂:回合時間條
	turn_bar = _make_bar(Color("ffb85c"), 10)
	root.add_child(turn_bar)

	var card_center := CenterContainer.new()
	root.add_child(card_center)
	card_panel = PanelContainer.new()
	var card_box := VBoxContainer.new()
	card_box.add_theme_constant_override("separation", 4)
	card_meta = Label.new()
	card_meta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_meta.add_theme_font_size_override("font_size", 24)
	card_box.add_child(card_meta)
	card_word = Label.new()
	card_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_word.add_theme_font_size_override("font_size", 72)
	card_box.add_child(card_word)
	card_rom = Label.new()
	card_rom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_rom.add_theme_font_size_override("font_size", 26)
	card_rom.add_theme_color_override("font_color", Color("8a7f9e"))
	card_box.add_child(card_rom)
	card_fuse = _make_bar(Color("ff7a7a"), 8)
	card_fuse.visible = false
	card_box.add_child(card_fuse)
	card_panel.add_child(card_box)
	# 卡面材質:優先用「純框」版(內容烤在圖上的版本會被九宮格拉花)
	card_panel.custom_minimum_size = Vector2(560, 190)
	var frame_path := CARD_FRAME if ResourceLoader.exists(CARD_FRAME) else CARD_FRONT
	if ResourceLoader.exists(frame_path):
		var sbt := StyleBoxTexture.new()
		sbt.texture = load(frame_path)
		sbt.texture_margin_left = 28.0
		sbt.texture_margin_right = 28.0
		sbt.texture_margin_top = 28.0
		sbt.texture_margin_bottom = 28.0
		sbt.content_margin_left = 18.0
		sbt.content_margin_right = 18.0
		sbt.content_margin_top = 12.0
		sbt.content_margin_bottom = 12.0
		card_panel.add_theme_stylebox_override("panel", sbt)
		_card_textured = true
	card_center.add_child(card_panel)

	opt_grid = GridContainer.new()
	opt_grid.columns = 2
	opt_grid.add_theme_constant_override("h_separation", 10)
	opt_grid.add_theme_constant_override("v_separation", 10)
	root.add_child(opt_grid)

	var mid_spacer := Control.new()
	mid_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(mid_spacer)

	# 我方(舞台左下)+ 資訊框(舞台右下,寶可夢式)
	player_avatar = _create_player_avatar()
	_arena.add_child(player_avatar)
	var pbox := PanelContainer.new()
	pbox.anchor_left = 1.0
	pbox.anchor_right = 1.0
	pbox.anchor_top = 1.0
	pbox.anchor_bottom = 1.0
	pbox.offset_left = -356
	pbox.offset_right = -16
	pbox.offset_top = -196
	pbox.offset_bottom = -70
	var pbars := VBoxContainer.new()
	pbars.add_theme_constant_override("separation", 6)
	player_name_label = Label.new()
	player_name_label.text = cls["name"]
	player_name_label.add_theme_font_size_override("font_size", 24)
	pbars.add_child(player_name_label)
	player_hp_bar = _make_bar(Color("ff6b6b"), 20)
	player_hp_bar.max_value = player_max_hp
	player_hp_bar.value = player_hp
	pbars.add_child(player_hp_bar)
	mp_bar = _make_bar(Color("6fb7ff"), 12)
	mp_bar.value = 0.0
	pbars.add_child(mp_bar)
	pbox.add_child(pbars)
	_arena.add_child(pbox)

	# 底部 HUD
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 12)
	skill_btn = Button.new()
	skill_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skill_btn.custom_minimum_size = Vector2(0, 80)
	skill_btn.add_theme_font_size_override("font_size", 26)
	skill_btn.icon = UiIcons.job_icon(String(cls.get("id", "")))
	skill_btn.add_theme_constant_override("icon_max_width", 30)
	_apply_wood_style(skill_btn)
	skill_btn.pressed.connect(_on_skill)
	bottom.add_child(skill_btn)
	# C1 補血鈕(HP<40% 時閃現;1 顆橘子回 1/3,每場 2 次)
	heal_btn = Button.new()
	heal_btn.text = "×1 回血"
	heal_btn.icon = UiIcons.tex("orange")
	heal_btn.add_theme_constant_override("icon_max_width", 28)
	heal_btn.custom_minimum_size = Vector2(190, 80)
	heal_btn.add_theme_font_size_override("font_size", 24)
	_apply_wood_style(heal_btn)
	heal_btn.visible = false
	heal_btn.pressed.connect(_on_heal)
	bottom.add_child(heal_btn)
	var blink := create_tween().set_loops()
	blink.tween_property(heal_btn, "modulate", Color(1, 0.75, 0.55, 1.0), 0.35)
	blink.tween_property(heal_btn, "modulate", Color.WHITE, 0.35)
	# D2 泡菜炸彈(地圖草叢稀有掉落;敵人 -15% 最大 HP)
	item_btn = Button.new()
	item_btn.text = "泡菜炸彈"
	item_btn.icon = UiIcons.tex("bomb") if UiIcons.tex("bomb") != null else UiIcons.tex("potion")
	item_btn.add_theme_constant_override("icon_max_width", 28)
	item_btn.custom_minimum_size = Vector2(190, 80)
	item_btn.add_theme_font_size_override("font_size", 24)
	_apply_wood_style(item_btn)
	item_btn.visible = false
	item_btn.pressed.connect(_on_bomb)
	bottom.add_child(item_btn)
	combo_label = Label.new()
	combo_label.add_theme_font_size_override("font_size", 32)
	combo_label.add_theme_color_override("font_color", Color("ffb85c"))
	bottom.add_child(combo_label)
	root.add_child(bottom)

	# C5 背水一戰紅暈(HP<25% 顯示)
	_rage_fx = PanelContainer.new()
	var rstyle := StyleBoxFlat.new()
	rstyle.bg_color = Color(0, 0, 0, 0)
	rstyle.border_color = Color(0.9, 0.15, 0.15, 0.30)
	rstyle.set_border_width_all(18)
	_rage_fx.add_theme_stylebox_override("panel", rstyle)
	_rage_fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rage_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rage_fx.visible = false
	add_child(_rage_fx)
	var pulse := create_tween().set_loops()
	pulse.tween_property(_rage_fx, "modulate", Color(1, 1, 1, 0.35), 0.5)
	pulse.tween_property(_rage_fx, "modulate", Color.WHITE, 0.5)

	# 飛卡(抽卡動畫用,平時隱藏)
	if ResourceLoader.exists(CARD_BACK):
		_fly_card = TextureRect.new()
		_fly_card.texture = load(CARD_BACK)
		_fly_card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_fly_card.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_fly_card.size = Vector2(130, 190)
		_fly_card.visible = false
		_fly_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_fly_card)

	# Toast(疊在舞台中央最上層)
	toast_label = Label.new()
	toast_label.set_anchors_preset(Control.PRESET_CENTER)
	toast_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast_label.grow_vertical = Control.GROW_DIRECTION_BOTH
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.add_theme_font_size_override("font_size", 32)
	toast_label.visible = false
	_arena.add_child(toast_label)

# ─────────────────────────── 計時主迴圈 ───────────────────────────

func _process(delta: float) -> void:
	if phase == Phase.OVER or anim_lock:
		return
	# 全局時鐘(演出時凍結)
	_match_tick += delta
	if _match_tick >= 1.0:
		_match_tick -= 1.0
		match_left -= 1.0
		match_label.text = "%d:%02d" % [int(match_left) / 60, int(match_left) % 60]
		if match_left <= 0.0:
			_end_game(player_hp / player_max_hp >= enemy_hp / enemy_max_hp, "時間到")
			return
	# 回合條
	if phase == Phase.PLAYER_TURN or phase == Phase.ENEMY_TURN:
		turn_left -= delta
		turn_bar.value = clampf(turn_left / turn_total * 100.0, 0.0, 100.0)
		if turn_left <= 0.0:
			_on_turn_timeout()
			return
	# 對方出招引信
	if phase == Phase.ENEMY_TURN and fuse_active:
		fuse_left -= delta
		card_fuse.value = clampf(fuse_left / fuse_total * 100.0, 0.0, 100.0)
		if fuse_left <= 0.0:
			fuse_active = false
			_enemy_attack_lands(7.0 * e_atk_mult)

func _on_turn_timeout() -> void:
	if phase == Phase.PLAYER_TURN:
		_toast("⌛ 時間到,換對手進攻", 0.9)
		_start_enemy_turn()
	elif phase == Phase.ENEMY_TURN:
		fuse_active = false
		_start_player_turn()

# ─────────────────────────── 我方回合 ───────────────────────────

func _start_player_turn() -> void:
	if phase == Phase.OVER:
		return
	phase = Phase.PLAYER_TURN
	turn_total = float(cls["turn"])
	turn_left = turn_total
	turn_banner.text = "你的回合 ── 快速答題連續攻擊!"
	_set_turn_bar_color(Color("ffb85c"))
	_update_hud()
	_present_player_card()

func _next_player_card() -> Dictionary:
	if deck_idx >= deck.size():
		deck.shuffle()
		deck_idx = 0
	var c: Dictionary = deck[deck_idx]
	deck_idx += 1
	return c

func _present_player_card() -> void:
	if phase != Phase.PLAYER_TURN:
		return
	current_card = _next_player_card()
	_render_card(current_card, false, false)
	_show_options(current_card, true)
	_maybe_trick()

## B2 敵方干擾:每張新題 25% 機率發動(toast 大字提示,避免被當 UX bug)
func _maybe_trick() -> void:
	var tricks: Array = monster.get("tricks", [])
	if tricks.is_empty() or randf() >= 0.25:
		return
	match String(tricks[randi() % tricks.size()]):
		"fog":
			_toast("〜 遺忘之霧干擾!字跡霧化中⋯", 1.2)
			card_word.modulate = Color(1, 1, 1, 0.06)
			var t := create_tween()
			t.tween_property(card_word, "modulate", Color.WHITE, 2.2)
		"shrink":
			_toast("〜 遺忘之霧干擾!文字縮小了", 1.2)
			card_word.add_theme_font_size_override("font_size", 36)
		"chaos":
			_toast("〜 遺忘之霧干擾!選項增生", 1.2)
			_show_options(current_card, true, 2)
		"shake":
			_toast("〜 遺忘之霧干擾!卡片震動", 1.2)
			var origin := card_panel.position
			var t := create_tween()
			for i in range(10):
				t.tween_property(card_panel, "position",
					origin + Vector2(randf_range(-7, 7), randf_range(-5, 5)), 0.15)
			t.tween_property(card_panel, "position", origin, 0.1)

func _on_player_correct(card: Dictionary, rt: float) -> void:
	tutorial_event.emit("first_correct")
	_play_sfx("correct")
	_count_swift(rt)
	answers.append({"id": card["id"], "correct": true, "rt": rt})
	GameState.add_star(card["id"], 1)
	combo += 1
	max_combo = maxi(max_combo, combo)
	var chain := 1.05 if last_theme == String(card["t"]) else 1.0
	last_theme = String(card["t"])
	var combo_mult: float = minf(2.0, 1.0 + combo * 0.10)
	var dmg: float = float(cls["atk"]) * _speed_mult(rt) * combo_mult \
		* GameState.star_mult(card["id"]) * chain * deck_atk_mult * p_atk_mult * _rage_mult()
	var gain := (12.0 + minf(8.0, combo * 2.0)) * mp_mult
	if cheer_left > 0:
		gain *= 2.0
		cheer_left -= 1
	mp = minf(100.0, mp + gain)
	var big: bool = skill_armed and String(cls["id"]) == "knight"
	if big:
		skill_armed = false
		if randf() < 0.15:
			# B3 斬鐵:一擊必殺
			dmg = enemy_hp * 10.0
			_flash_screen(Color(1, 1, 1, 0.85))
			_toast("☆☆ 一 擊 必 殺 !! ☆☆", 1.6)
		else:
			dmg *= 3.0 * skill_mult
			_toast("★ 怒擊發動!傷害 ×3", 1.2)
	_update_hud()
	await director.play(true, big, cls["color"], _damage_enemy.bind(dmg))
	if phase == Phase.PLAYER_TURN:
		_present_player_card()

func _on_player_wrong(card: Dictionary) -> void:
	tutorial_event.emit("first_wrong")
	_play_sfx("wrong")
	answers.append({"id": card["id"], "correct": false, "rt": -1.0})
	GameState.add_star(card["id"], -1)
	if encore_armed:
		# 詩人「安可」:卡片不被搶、連擊不歸零(仍扣星、仍挨打)
		encore_armed = false
		_toast("♪ 安可!「%s」沒被搶走\n正解:%s" % [card["w"], card["m"]], 1.8)
		_update_hud()
		await director.play(false, false, Color("ff7a7a"), _damage_player.bind(6.0 * e_atk_mult))
		if phase == Phase.PLAYER_TURN:
			_present_player_card()
		return
	combo = 0
	last_theme = ""
	enemy_deck.append({"card": card, "stolen": true})
	if not wrong_words.has(card["id"]):
		wrong_words[card["id"]] = {"card": card, "recovered": false}
	_toast("✖ 答錯!「%s」被搶走了\n正解:%s" % [card["w"], card["m"]], 1.8)
	_update_hud()
	await director.play(false, false, Color("ff7a7a"), _damage_player.bind(6.0 * e_atk_mult))
	if phase == Phase.PLAYER_TURN:
		_present_player_card()

# ─────────────────────────── 對方回合 ───────────────────────────

func _start_enemy_turn() -> void:
	if phase == Phase.OVER:
		return
	# 武僧禪定封印:敵人跳過回合(B3)
	if seal_turns > 0:
		seal_turns -= 1
		enemy_avatar.modulate = Color(0.72, 0.66, 0.48, 1.0)
		_toast("卍 封印中!敵人無法行動(剩 %d 回合)" % seal_turns, 1.3)
		if seal_turns == 0:
			var t := create_tween()
			t.tween_interval(0.9)
			t.tween_property(enemy_avatar, "modulate", Color.WHITE, 0.4)
		_start_player_turn()
		return
	enemy_avatar.modulate = Color.WHITE
	phase = Phase.ENEMY_TURN
	tutorial_event.emit("enemy_turn")
	combo = 0
	last_theme = ""
	turn_total = ENEMY_TURN_TIME
	turn_left = turn_total
	turn_banner.text = "對手回合 ── 看中文,搶答韓文反擊!"
	_set_turn_bar_color(Color("ff7a7a"))
	_update_hud()
	_present_enemy_card()

func _present_enemy_card() -> void:
	if phase != Phase.ENEMY_TURN:
		return
	var stolen_idx := -1
	for i in range(enemy_deck.size()):
		if enemy_deck[i]["stolen"]:
			stolen_idx = i
			break
	if stolen_idx >= 0 and randf() < 0.7:
		enemy_pick = enemy_deck[stolen_idx]
	else:
		enemy_pick = enemy_deck[randi() % enemy_deck.size()]
	current_card = enemy_pick["card"]
	_render_card(current_card, enemy_pick["stolen"], true, true)   # B1 反向出題
	_show_options(current_card, false)
	fuse_total = randf_range(FUSE_MIN, FUSE_MAX) * fuse_scale
	fuse_left = fuse_total
	fuse_active = true

func _enemy_attack_lands(dmg: float) -> void:
	# 由 _process 觸發(不能 await),fire-and-forget 協程
	_resolve_enemy_attack(dmg)

func _resolve_enemy_attack(dmg: float) -> void:
	await director.play(false, false, Color("ff7a7a"), _damage_player.bind(dmg))
	if phase == Phase.ENEMY_TURN:
		_present_enemy_card()

func _on_counter_correct(card: Dictionary, rt: float) -> void:
	fuse_active = false
	_play_sfx("correct")
	_count_swift(rt)
	answers.append({"id": card["id"], "correct": true, "rt": rt})
	var was_stolen: bool = enemy_pick["stolen"]
	# B1 反向出題(中譯韓)較難 → 星數與傷害都加成:奪回 +2 星,一般 +1
	GameState.add_star(card["id"], 2 if was_stolen else 1)
	if was_stolen:
		enemy_pick["stolen"] = false
		enemy_deck.erase(enemy_pick)
		deck.append(card)
		if wrong_words.has(card["id"]):
			wrong_words[card["id"]]["recovered"] = true
		_toast("★ 反擊!奪回「%s」(+2★)" % card["w"], 1.1)
	else:
		_toast("★ 反擊!", 0.8)
	var dmg: float = 6.0 * 1.5 * GameState.star_mult(card["id"]) * _speed_mult(rt) \
		* p_atk_mult * _rage_mult()
	_update_hud()
	await director.play(true, false, cls["color"], _damage_enemy.bind(dmg))
	if phase == Phase.ENEMY_TURN:
		_present_enemy_card()

func _on_counter_wrong(card: Dictionary) -> void:
	fuse_active = false
	_play_sfx("wrong")
	answers.append({"id": card["id"], "correct": false, "rt": -1.0})
	if not wrong_words.has(card["id"]):
		wrong_words[card["id"]] = {"card": card, "recovered": false}
	_toast("✖ 反擊失誤!正解:%s(%s)" % [card["w"], card["m"]], 1.3)
	await director.play(false, false, Color("ff7a7a"), _damage_player.bind(10.0 * e_atk_mult))
	if phase == Phase.ENEMY_TURN:
		_present_enemy_card()

# ─────────────────────────── 卡片與選項 ───────────────────────────

func _render_card(card: Dictionary, stolen: bool, with_fuse: bool, reversed := false) -> void:
	var theme_n: String = GameState.THEME_NAME.get(card["t"], String(card["t"]))
	var stars := "★".repeat(GameState.star_of(card["id"])) \
		+ "☆".repeat(5 - GameState.star_of(card["id"]))
	card_meta.text = "%s  %s%s" % [theme_n, stars, ("  ✖ 被搶走的卡" if stolen else "")]
	# B1 反向出題:反擊顯示中文,選韓文
	if reversed:
		card_word.text = String(card["m"])
		card_rom.text = "↩ 選出正確的韓文!"
	else:
		card_word.text = String(card["w"])
		card_rom.text = String(card["r"])
	# 重置干擾殘留(B2)
	card_word.modulate = Color.WHITE
	card_word.add_theme_font_size_override("font_size", 72)
	if not _card_textured:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("f7f0e3")
		sb.set_corner_radius_all(16)
		sb.border_width_top = 10
		sb.border_color = GameState.THEME_COLOR.get(card["t"], Color.GRAY)
		card_panel.add_theme_stylebox_override("panel", sb)
	card_word.add_theme_color_override("font_color", Color("2a2334"))
	card_meta.add_theme_color_override("font_color",
		GameState.THEME_COLOR.get(card["t"], Color("7a7090")).darkened(0.25))
	card_fuse.visible = with_fuse
	card_fuse.value = 100.0
	# 抽卡動畫:卡背從牌庫(右上)飛到卡位 → 翻面彈開
	var fly := _fly_card != null and card_panel.size.y > 0.0
	if fly:
		_fly_card.visible = true
		_fly_card.pivot_offset = _fly_card.size / 2.0
		_fly_card.global_position = Vector2(size.x - 170.0, 30.0)
		_fly_card.rotation_degrees = -25.0
		_fly_card.scale = Vector2(0.5, 0.5)
		var target: Vector2 = card_panel.global_position \
			+ card_panel.size / 2.0 - _fly_card.size / 2.0
		var ft := create_tween()
		ft.set_parallel(true)
		ft.tween_property(_fly_card, "global_position", target, 0.22) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		ft.tween_property(_fly_card, "rotation_degrees", 0.0, 0.22)
		ft.tween_property(_fly_card, "scale", Vector2(0.95, 0.95), 0.22)
		ft.chain().tween_callback(func() -> void: _fly_card.visible = false)
	# 翻面彈開(飛卡到位後接手)
	card_panel.pivot_offset = card_panel.size / 2.0
	card_panel.scale = Vector2(0.0, 0.92)
	var tw := create_tween()
	if fly:
		tw.tween_interval(0.2)
	tw.tween_property(card_panel, "scale", Vector2(1.05, 1.0), 0.16) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(card_panel, "scale", Vector2.ONE, 0.08)
	_play_sfx("flip")
	# 正式版掛載點:翻卡瞬間播 card["audio"](R2 manifest)

func _show_options(card: Dictionary, player_mode: bool, extra := 0) -> void:
	for c in opt_grid.get_children():
		c.queue_free()
	var n := mini(int(cls["opts"]) + extra, 6)
	# B1:我方=韓選中;反擊=中選韓
	var opts: Array = VocabDB.build_options(card, n) if player_mode \
		else VocabDB.build_options_kr(card, n)
	answer_t0 = Time.get_ticks_msec()
	for m in opts:
		var b := Button.new()
		b.text = String(m)
		b.custom_minimum_size = Vector2(0, 96)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 34)
		_apply_wood_style(b)
		b.pressed.connect(_on_option_pressed.bind(String(m), card, player_mode))
		opt_grid.add_child(b)

func _on_option_pressed(meaning: String, card: Dictionary, player_mode: bool) -> void:
	if anim_lock:
		return
	if player_mode and phase != Phase.PLAYER_TURN:
		return
	if not player_mode and phase != Phase.ENEMY_TURN:
		return
	var rt := float(Time.get_ticks_msec() - answer_t0) / 1000.0
	for c in opt_grid.get_children():
		c.disabled = true
	# B1:反擊模式比對韓文
	var answer_key := "m" if player_mode else "w"
	var correct := meaning == String(card[answer_key])
	if player_mode:
		if correct:
			_on_player_correct(card, rt)
		else:
			_on_player_wrong(card)
	else:
		if correct:
			_on_counter_correct(card, rt)
		else:
			_on_counter_wrong(card)

func _speed_mult(rt: float) -> float:
	if rt <= 1.5:
		return 1.5
	if rt <= 3.0:
		return 1.25
	return 1.0

## ⚡神速計數(保留為統計;職業改由六軸主軸判定,不再是解鎖條件)
func _count_swift(rt: float) -> void:
	if rt > 1.5:
		return
	GameState.swift_count += 1
	if GameState.swift_count == GameState.SWIFT_UNLOCK:
		_toast("★ 風一般的速度……\n遊俠的影子從樹梢掠過!", 1.8)

# ─────────────────────────── 傷害與技能 ───────────────────────────

## B4 五行相剋:我剋敵 ×1.3、敵剋我 ×0.8(彩不剋不被剋)
func _elem_mult() -> float:
	var pe := String(cls.get("element", ""))
	var ee := String(monster.get("element", ""))
	if pe.is_empty() or ee.is_empty():
		return 1.0
	if String(GameState.ELEMENT_COUNTERS.get(pe, "")) == ee:
		return 1.3
	if String(GameState.ELEMENT_COUNTERS.get(ee, "")) == pe:
		return 0.8
	return 1.0

func _damage_enemy(amount: float) -> void:
	# B4 閃避/格擋
	if randf() < float(monster.get("evade", 0.0)):
		_toast("敵人閃避了!", 0.8)
		_float_dmg_text(enemy_avatar, "MISS", Color("9fb2c9"))
		return
	var amt := amount * _elem_mult()
	if randf() < float(monster.get("block", 0.0)):
		amt *= 0.4
		_toast("敵人格擋!傷害大減", 0.8)
	enemy_hp = maxf(0.0, enemy_hp - amt)
	_play_sfx("hit")
	_float_dmg(enemy_avatar, amt, Color("ffb85c"))
	# E2 打擊分級:小/中/大招震動
	_shake_stage(3.0 if amt < 15.0 else (6.0 if amt < 40.0 else 12.0))
	_update_hud()
	_check_end()

## E2 舞台震動(打擊感分級)
func _shake_stage(intensity: float) -> void:
	if _arena == null:
		return
	var t := create_tween()
	for i in range(5):
		t.tween_property(_arena, "position",
			Vector2(randf_range(-1, 1), randf_range(-1, 1)) * intensity, 0.04)
	t.tween_property(_arena, "position", Vector2.ZERO, 0.05)

## 全屏閃光(必殺演出)
func _flash_screen(col: Color) -> void:
	var f := ColorRect.new()
	f.color = col
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(f)
	var t := create_tween()
	t.tween_property(f, "modulate", Color(1, 1, 1, 0), 0.55)
	t.tween_callback(f.queue_free)

func _float_dmg_text(over: Control, text: String, color: Color) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 40)
	l.add_theme_color_override("font_color", color)
	add_child(l)
	l.global_position = over.global_position + Vector2(over.size.x * 0.3, -10)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position", l.position + Vector2(0, -50), 0.7)
	tw.tween_property(l, "modulate", Color(1, 1, 1, 0), 0.7)
	tw.chain().tween_callback(l.queue_free)

func _damage_player(amount: float) -> void:
	if dodge:
		dodge = false
		_toast("★ 瞬影!閃避並自動反擊", 1.0)
		_damage_enemy(8.0 * p_atk_mult)   # B3 瞬影反擊
		return
	player_hp = maxf(0.0, player_hp - amount)
	_play_sfx("hit")
	_float_dmg(player_avatar, amount, Color("ff7a7a"))
	_shake_stage(4.0 if amount < 9.0 else 7.0)
	_update_hud()
	_check_end()

func _on_skill() -> void:
	if phase != Phase.PLAYER_TURN or mp < float(cls["skill_cost"]):
		return
	mp -= float(cls["skill_cost"])
	match String(cls["id"]):
		"knight":
			skill_armed = true
			_toast("★ 怒擊・斬鐵蓄力!下一擊 ×3(15% 必殺)", 1.0)
		"ranger":
			dodge = true
			_toast("★ 瞬影待命!閃過下次攻擊並反擊", 1.0)
		"sage":
			turn_left += 5.0 * skill_mult
			turn_total += 5.0 * skill_mult
			_strike_wrong_option()
			_toast("⏳ 時間漣漪!+%d 秒,並劃掉一個錯誤選項" % int(5.0 * skill_mult), 1.0)
		"bard":
			encore_armed = true
			_toast("♪ 安可待命!下次答錯:卡不被搶、連擊保留", 1.0)
		"monk":
			seal_turns = 2
			_flash_screen(Color(1.0, 0.72, 0.28, 0.35))
			_toast("卍 禪定封印!敵人 2 回合無法行動", 1.3)
		"idol":
			cheer_left = 3
			_toast("♥ 應援開始!3 次答對 MP ×2", 1.0)
	_update_hud()

## B3 賢者:劃掉當前題目一個錯誤選項
func _strike_wrong_option() -> void:
	if phase != Phase.PLAYER_TURN or current_card.is_empty():
		return
	var correct := String(current_card["m"])
	for c in opt_grid.get_children():
		var b := c as Button
		if b != null and not b.disabled and b.text != correct and not b.text.begins_with("✗"):
			b.text = "✗ " + b.text
			b.disabled = true
			return

# ─────────────────────────── 雜項 UI ───────────────────────────

func _set_turn_bar_color(color: Color) -> void:
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.set_corner_radius_all(8)
	turn_bar.add_theme_stylebox_override("fill", fill)

func _update_hud() -> void:
	player_hp_bar.value = player_hp
	enemy_hp_bar.value = enemy_hp
	mp_bar.value = mp
	if enemy_name_label:
		var badge := ""
		if monster.has("element"):
			badge = "【%s】" % String(monster["element"])
		enemy_name_label.text = "%s%s   %d/%d" % [
			String(monster.get("name", "")), badge, int(ceil(enemy_hp)), int(enemy_max_hp)]
	if player_name_label:
		player_name_label.text = "%s   %d/%d" % [
			String(cls.get("name", "")), int(round(player_hp)), int(round(player_max_hp))]
	combo_label.text = "連擊 %d" % combo
	deck_label.text = "牌庫 %d  " % (deck.size() - deck_idx)
	var stolen_n := 0
	for e in enemy_deck:
		if e["stolen"]:
			stolen_n += 1
	stolen_label.text = "被搶 %d" % stolen_n
	# C1 補血鈕:瀕血才閃現
	if heal_btn:
		var show_heal: bool = phase != Phase.OVER and player_hp > 0.0 \
			and player_hp < player_max_hp * 0.4 \
			and heals_used < 2 and GameState.orange_balance > 0
		heal_btn.visible = show_heal
		if show_heal:
			heal_btn.text = "回血(橘子 %d)" % GameState.orange_balance
	# D2 炸彈鈕:我方回合且持有時顯示
	if item_btn:
		item_btn.visible = phase == Phase.PLAYER_TURN \
			and GameState.item_count("kimchi_bomb") > 0
	# C5 背水一戰紅暈
	if _rage_fx:
		_rage_fx.visible = phase != Phase.OVER and player_hp > 0.0 \
			and player_hp < player_max_hp * 0.25
	if skill_armed:
		skill_btn.text = "技能已啟動"
		skill_btn.disabled = true
	else:
		skill_btn.text = "%s(MP %d)" % [cls["skill_name"], int(cls["skill_cost"])]
		skill_btn.disabled = mp < float(cls["skill_cost"]) or phase != Phase.PLAYER_TURN
		if not skill_btn.disabled:
			tutorial_event.emit("skill_ready")

var _toast_seq := 0

func _toast(msg: String, secs: float) -> void:
	toast_label.text = msg
	toast_label.visible = true
	_toast_seq += 1
	var my := _toast_seq
	await get_tree().create_timer(secs).timeout
	if is_instance_valid(toast_label) and _toast_seq == my:
		toast_label.visible = false

func _float_dmg(over: Control, amount: float, color: Color) -> void:
	var l := Label.new()
	l.text = "-%d" % int(round(amount))
	l.add_theme_font_size_override("font_size", 48)
	l.add_theme_color_override("font_color", color)
	add_child(l)
	l.global_position = over.global_position + Vector2(over.size.x * 0.3, -10)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "position", l.position + Vector2(0, -60), 0.8)
	tw.tween_property(l, "modulate", Color(1, 1, 1, 0), 0.8)
	tw.chain().tween_callback(l.queue_free)

# ─────────────────────────── 結束 ───────────────────────────

## C5 背水一戰:HP<25% 攻擊 ×1.3
func _rage_mult() -> float:
	return 1.3 if player_hp < player_max_hp * 0.25 else 1.0

## C1 戰鬥吃橘子
func _on_heal() -> void:
	if heals_used >= 2 or GameState.orange_balance <= 0 or player_hp <= 0.0:
		return
	heals_used += 1
	GameState.orange_balance -= 1
	GameState.save()
	var amt := player_max_hp / 3.0
	player_hp = minf(player_max_hp, player_hp + amt)
	_play_sfx("correct")
	_float_dmg_text(player_avatar, "+%d" % int(amt), Color("8bd450"))
	_toast("咬了一口橘子!(本場剩 %d 次)" % (2 - heals_used), 1.0)
	_update_hud()

## D2 泡菜炸彈:敵人直接 -15% 最大 HP
func _on_bomb() -> void:
	if phase != Phase.PLAYER_TURN or not GameState.use_item("kimchi_bomb"):
		return
	_flash_screen(Color(1.0, 0.45, 0.25, 0.5))
	_toast("泡菜炸彈!辣到冒煙!", 1.2)
	_play_sfx("hit")
	var amt := enemy_max_hp * 0.15
	enemy_hp = maxf(0.0, enemy_hp - amt)   # 道具傷害無視格擋/閃避
	_float_dmg(enemy_avatar, amt, Color("ff8a5c"))
	_update_hud()
	_check_end()

func _check_end() -> void:
	if enemy_hp <= 0.0:
		_end_game(true, "擊倒對手")
	elif player_hp <= 0.0:
		_on_player_down()

## C2/C3:我方倒下 → 昏倒;魔王戰可換水豚車輪接力
func _on_player_down() -> void:
	if phase == Phase.OVER:
		return
	# 練功場/教學首戰不昏倒(善待新手)
	var exempt: bool = bool(monster.get("training", false)) \
		or String(monster.get("uid", "")) == "intro_slime"
	if not exempt:
		GameState.faint_job(String(cls["id"]))
	if bool(monster.get("boss", false)):
		var cands := _relay_candidates()
		if not cands.is_empty():
			_show_relay_panel(cands)
			return
	_end_game(false, "被擊倒")

func _relay_candidates() -> Array:
	var out: Array = []
	for c in GameState.CLASSES:
		var jid := String(c["id"])
		if jid == String(cls["id"]):
			continue
		if GameState.job_unlocked(jid) and not GameState.is_fainted(jid):
			out.append(c)
	return out

var _relay_panel: Control = null

func _show_relay_panel(cands: Array) -> void:
	phase = Phase.IDLE
	fuse_active = false
	_relay_panel = Control.new()
	_relay_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_relay_panel)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.07, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_relay_panel.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_relay_panel.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(600, 0)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	var title := Label.new()
	title.text = "%s 昏倒了!\n換一隻水豚接力?(魔王 HP 保留)" % String(cls["name"])
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color("ff9a9a"))
	box.add_child(title)
	var jrow := HBoxContainer.new()
	jrow.alignment = BoxContainer.ALIGNMENT_CENTER
	jrow.add_theme_constant_override("separation", 8)
	var stage := maxi(GameState.evo_stage(), 0)
	for c in cands:
		var b := Button.new()
		b.custom_minimum_size = Vector2(88, 88)
		b.expand_icon = true
		b.tooltip_text = String(c["name"])
		var icon_path := GameState.capy_sprite(String(c["id"]), stage)
		if ResourceLoader.exists(icon_path):
			b.icon = load(icon_path)
		var picked: Dictionary = c
		b.pressed.connect(func() -> void: _relay_swap(picked))
		jrow.add_child(b)
	box.add_child(jrow)
	var giveup := Button.new()
	giveup.text = "撤退⋯"
	giveup.custom_minimum_size = Vector2(0, 64)
	giveup.add_theme_font_size_override("font_size", 24)
	giveup.pressed.connect(func() -> void:
		_relay_panel.queue_free()
		_relay_panel = null
		_end_game(false, "被擊倒"))
	box.add_child(giveup)

func _relay_swap(new_cls: Dictionary) -> void:
	_relay_panel.queue_free()
	_relay_panel = null
	cls = new_cls
	GameState.chosen_job = String(cls["id"])
	GameState.selected_class = cls
	GameState.save()
	# 重置我方狀態(敵方 HP/被搶卡保留)
	player_hp = player_max_hp
	mp = 0.0
	combo = 0
	skill_armed = false
	dodge = false
	encore_armed = false
	seal_turns = 0
	cheer_left = 0
	# 重建立繪與技能鈕
	var old := player_avatar
	player_avatar = _create_player_avatar()
	_arena.add_child(player_avatar)
	old.queue_free()
	skill_btn.icon = UiIcons.job_icon(String(cls.get("id", "")))
	_play_sfx("victory")
	_toast("★ %s 接力上場!" % String(cls["name"]), 1.4)
	_update_hud()
	_start_player_turn()

func _end_game(win: bool, reason: String) -> void:
	if phase == Phase.OVER:
		return
	phase = Phase.OVER
	AudioManager.stop_music()
	if win:
		_play_sfx("victory")
	var total := answers.size()
	var right := 0
	var rt_sum := 0.0
	var rt_n := 0
	var word_ids := {}
	for a in answers:
		word_ids[a["id"]] = true
		if a["correct"]:
			right += 1
		if a["rt"] >= 0.0:
			rt_sum += a["rt"]
			rt_n += 1
	var data := {
		"win": win,
		"reason": reason,
		"right": right,
		"accuracy": (float(right) / total * 100.0) if total > 0 else 0.0,
		"avg_rt": (rt_sum / rt_n) if rt_n > 0 else 0.0,
		"max_combo": max_combo,
		"words_seen": word_ids.size(),
		"wrong_words": wrong_words.values(),
	}
	# 讓最後一擊的演出播完再切結算
	await get_tree().create_timer(0.8).timeout
	battle_over.emit(data)
