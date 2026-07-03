extends Control
## Main ── 畫面路由

const IntroScreen := preload("res://scripts/intro_screen.gd")
const VillageHub := preload("res://scripts/village_hub.gd")
const CharacterSelect := preload("res://scripts/character_select.gd")
const WorldMap := preload("res://scripts/world_map.gd")
const DeckScreen := preload("res://scripts/deck_screen.gd")
const DexScreen := preload("res://scripts/dex_screen.gd")
const BattleController := preload("res://scripts/battle_controller.gd")
const ResultScreen := preload("res://scripts/result_screen.gd")

var current: Control = null
var pending_monster: Dictionary = {}   # 地圖 → 戰鬥的怪物資料

## 開場首戰(分鏡 5:村口的小遺忘怪,較弱、引信慢)
const INTRO_MONSTER := {
	"uid": "intro_slime", "name": "年糕史萊姆", "theme": "daily_life",
	"hp": 50.0, "fuse": 1.25, "color": Color("efe0cf"),
	"sprite": "res://assets/enemies/slime_tteok.png",
	"element": "土",   # 教學戰不放干擾/守備,先學乾淨的迴圈
}

## 練功場:村長陪練。引信超慢(攻擊很慢)、攻擊力極低 → 最低難度,純練習。
const SPARRING_ELDER := {
	"uid": "training_elder", "name": "村長(陪練)", "theme": "daily_life",
	"hp": 80.0, "fuse": 3.0, "atk": 0.15, "color": Color("d9b285"),
	"sprite": "res://assets/characters/elder.png",
	"training": true,
}

func _ready() -> void:
	# 整體底色(夜幕)
	var bg := ColorRect.new()
	bg.color = Color("241f38")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	if GameState.intro_done:
		show_village()
	else:
		show_intro()

var _intro_replay := false

func show_intro(replay: bool = false) -> void:
	_intro_replay = replay
	var i := IntroScreen.new()
	i.intro_finished.connect(_on_intro_finished)
	_swap(i)

func _on_intro_finished(go_battle: bool) -> void:
	if _intro_replay:
		show_village()   # 重看模式:結束一律回村,不重打首戰
		return
	GameState.intro_done = true
	GameState.save()
	if go_battle:
		GameState.selected_class = GameState.current_class()   # 主軸判定職業(分鏡 4)
		pending_monster = INTRO_MONSTER
		show_battle()
	else:
		show_village()

func _swap(screen: Control) -> void:
	if current:
		current.queue_free()
	current = screen
	current.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(current)

func show_village() -> void:
	var v := VillageHub.new()
	v.enter_map.connect(show_select)
	v.open_deck.connect(show_deck)
	v.open_dex.connect(show_dex)
	v.replay_intro.connect(show_intro.bind(true))
	v.enter_training.connect(show_training)
	_swap(v)

## 練功場:用目前出戰角色(沒選過則預設戰士)直接與村長對打
func show_training() -> void:
	if GameState.selected_class.is_empty():
		GameState.selected_class = GameState.current_class()
	pending_monster = SPARRING_ELDER
	show_battle()

func show_deck(from_map: bool = false) -> void:
	var d := DeckScreen.new()
	d.from_map = from_map
	d.back_to_village.connect(show_map if from_map else show_village)
	_swap(d)

func show_dex() -> void:
	var x := DexScreen.new()
	x.back_to_village.connect(show_village)
	_swap(x)

func show_select() -> void:
	var s := CharacterSelect.new()
	s.start_battle.connect(show_map)
	_swap(s)

func show_map() -> void:
	var m := WorldMap.new()
	m.encounter.connect(_on_encounter)
	m.back_to_village.connect(show_village)
	m.open_deck.connect(show_deck.bind(true))
	m.region_changed.connect(show_map)   # D3:換區 = 重建地圖(讀 current_region)
	_swap(m)

func _on_encounter(monster: Dictionary) -> void:
	pending_monster = monster
	show_battle()

func show_battle() -> void:
	var b := BattleController.new()
	b.monster = pending_monster
	b.battle_over.connect(show_result)
	_swap(b)

func show_result(data: Dictionary) -> void:
	var training := bool(pending_monster.get("training", false))
	GameState.last_match = data
	if not training:
		# XP(3.5):答對為主、勝利為輔(練功場不給 XP,避免刷等)
		GameState.add_xp(int(data.get("right", 0)) * 4 + (20 if data.get("win", false) else 5))
		if data.get("win", false) and pending_monster.has("uid"):
			WorldMap.mark_defeated(String(pending_monster["uid"]))
			if pending_monster.get("boss", false):
				GameState.bosses_defeated[String(pending_monster.get("region", ""))] = true
	for entry in data.get("wrong_words", []):
		GameState.stolen_history[entry["card"]["id"]] = true
	GameState.save()
	var r := ResultScreen.new()
	r.play_again.connect(show_battle)
	# 練功場結束回村;一般戰鬥回地圖
	r.back_to_select.connect(show_village if training else show_map)
	_swap(r)
