extends Node
## GameState ── 全域狀態(autoload)
## 角色定義、主題色、卡片星級、XP/等級、deck 配置(本地存檔)、結算資料轉交。

signal leveled_up(new_level: int)

const SAVE_PATH := "user://save.json"
const MAX_LEVEL := 10
const TOTAL_CARDS := 50
const SWIFT_UNLOCK := 50            # 刺客解鎖所需 ⚡神速 次數(3.7)

## 難度階層:p_atk 玩家攻擊 / fuse 對手反應時間(引信,越小越快)/ e_atk 對手攻擊
const DIFFICULTIES := [
	{"id": "easy", "name": "簡單", "p_atk": 1.2, "fuse": 1.25, "e_atk": 0.8},
	{"id": "normal", "name": "中等", "p_atk": 1.0, "fuse": 1.0, "e_atk": 1.0},
	{"id": "hard", "name": "困難", "p_atk": 0.9, "fuse": 0.85, "e_atk": 1.2},
	{"id": "hell", "name": "地獄", "p_atk": 0.8, "fuse": 0.7, "e_atk": 1.5},
]

## 地圖區域(GAME_CONTEXT.md 3.2)
const REGIONS := [
	{"id": "village_plain", "name": "村口・日常平原", "theme": "daily_life", "lv": 1},
	{"id": "tuktuk_station", "name": "嘟嘟車站", "theme": "movement_place", "lv": 3},
	{"id": "clock_market", "name": "鐘塔市集", "theme": "numbers_time", "lv": 5},
	{"id": "spring_street", "name": "心情溫泉街", "theme": "interest_emotion_money", "lv": 7},
	{"id": "academy_hill", "name": "書院後山", "theme": "study_work_media", "lv": 9},
	{"id": "spring_sanctum", "name": "言語泉禁域", "theme": "", "lv": 10},
]

## 六職業(六象限計劃書 §5.2:主軸決定職業;色鎖定 App Color+Theme)
const CLASSES := [
	{
		"id": "bard", "name": "吟遊詩人水豚", "role": "火・開口度 voice",
		"axis": "voice", "element": "火",
		"opts": 3, "atk": 8.0, "turn": 10.0, "color": Color("FF7F7F"),
		"skill_name": "安可", "skill_cost": 50,
		"skill_desc": "下次答錯:卡片不被搶、連擊不歸零",
	},
	{
		"id": "sage", "name": "賢者水豚", "role": "土・詞彙胃口 vocabulary",
		"axis": "vocabulary", "element": "土",
		"opts": 2, "atk": 5.0, "turn": 15.0, "color": Color("98D9C2"),
		"skill_name": "時間漣漪", "skill_cost": 40,
		"skill_desc": "本回合 +5 秒,並劃掉一個錯誤選項",
	},
	{
		"id": "idol", "name": "偶像水豚", "role": "水・文化沉浸 culture",
		"axis": "culture", "element": "水",
		"opts": 2, "atk": 6.0, "turn": 12.0, "color": Color("FF9AAE"),
		"skill_name": "應援", "skill_cost": 45, "skill_desc": "接下來 3 次答對 MP 獲得 ×2",
	},
	{
		"id": "knight", "name": "騎士水豚", "role": "金・闖關魂 challenge",
		"axis": "challenge", "element": "金",
		"opts": 4, "atk": 10.0, "turn": 10.0, "color": Color("87CEEB"),
		"skill_name": "怒擊・斬鐵", "skill_cost": 60,
		"skill_desc": "下一擊 ×3,15% 機率一擊必殺",
	},
	{
		"id": "monk", "name": "武僧水豚", "role": "木・持之以恆 consistency",
		"axis": "consistency", "element": "木",
		"opts": 3, "atk": 8.0, "turn": 12.0, "color": Color("FFB347"),
		"skill_name": "禪定封印", "skill_cost": 50, "skill_desc": "敵人 2 回合無法行動",
	},
	{
		"id": "ranger", "name": "遊俠水豚", "role": "彩・探索廣度 exploration",
		"axis": "exploration", "element": "彩",
		"opts": 3, "atk": 7.0, "turn": 10.0, "color": Color("E6E6FA"),
		"skill_name": "瞬影", "skill_cost": 50, "skill_desc": "閃過下次攻擊並自動反擊",
	},
]

## 五行相剋(B4):key 剋 value;彩(遊俠)不剋不被剋
const ELEMENT_COUNTERS := {"金": "木", "木": "土", "土": "水", "水": "火", "火": "金"}

const AXES := ["voice", "vocabulary", "culture", "challenge", "consistency", "exploration"]
const AXIS_NAME := {
	"voice": "開口度", "vocabulary": "詞彙胃口", "culture": "文化沉浸",
	"challenge": "闖關魂", "consistency": "持之以恆", "exploration": "探索廣度",
}
## 進化門檻:六軸總和 0–600(六象限計劃書 §5.1)
const EVO_THRESHOLDS := [120, 300, 480]   # s0→s1, s1→s2, s2→s3
const HATCH_COST := 30                    # 孵蛋橘子 🍊
const STAGE_NAME := ["史萊姆水豚", "幼獸", "立行", "人形・水豚使"]
## 圖鑑點亮:單軸分數門檻(各職業進化線各自點亮)
const DEX_AXIS_THRESHOLDS := [20, 50, 80]

const THEME_COLOR := {
	"daily_life": Color("f2a65a"),
	"movement_place": Color("6fd3c7"),
	"numbers_time": Color("8ea7ff"),
	"interest_emotion_money": Color("ff8fb1"),
	"study_work_media": Color("b9e07e"),
	"self_intro_people": Color("e0b0ff"),
}
const THEME_NAME := {
	"daily_life": "日常生活",
	"movement_place": "移動場所",
	"numbers_time": "數字時間",
	"interest_emotion_money": "興趣情感",
	"study_work_media": "學習工作",
	"self_intro_people": "自我介紹",
}

## 六象限 profile(App 為唯一量測源;Alpha 讀 user://profile.json 或除錯滑桿模擬)
var six_axis: Dictionary = {
	"voice": 30.0, "vocabulary": 42.0, "culture": 22.0,
	"challenge": 35.0, "consistency": 26.0, "exploration": 15.0,
}
var orange_balance := 45
var orange_pending := 0
var hatched := false
var dev_mode := false               # DEV:全解鎖(孵化/圖鑑/調和)+自由選職業
var dev_job := ""                   # DEV:職業覆寫("" = 依主軸判定)
var dev_stage := -2                 # DEV:進化階覆寫(-2=依六軸總和,0..3=強制)
var chosen_job := ""                # 玩家出戰職業("" = 依主軸;戰前彈窗可換)

## 職業解鎖:單軸 ≥20 即可選(與圖鑑幼獸點亮同門檻);主軸職業永遠可選
const JOB_UNLOCK_SCORE := 20.0

## 昏倒系統(C2):HP 歸零 → 該職業昏倒 30 分鐘;5 顆橘子立即甦醒
const FAINT_SECS := 30 * 60
const WAKE_COST := 5
var fainted: Dictionary = {}        # job_id -> 甦醒 unix 秒

## 地圖拾取(D2):草叢撿橘子,每日上限 5 顆(橘子主產出在 App,防通膨)
const ORANGE_PICK_CAP := 5
var orange_pick_date := ""          # yyyy-mm-dd
var orange_picked_today := 0
var items: Dictionary = {}          # 道具:{"kimchi_bomb": n}(炸彈限帶 1)
var treasures_found: Dictionary = {} # D4 秘寶:uid -> true(永久)

var selected_class: Dictionary = {}
var stars: Dictionary = {}          # word_id -> 0..5(跨局保存)
var last_match: Dictionary = {}     # 結算畫面資料
var xp := 0                         # 當前等級內累積經驗
var level := 1
var deck_config: Array = []         # 出戰卡組 word_id 清單(空 = 全卡組)
var stolen_history: Dictionary = {} # word_id -> true(曾被搶走,單字本建議用)
var tutorial_done := false
var tutorial_ask_off := false       # 開戰前不再詢問「要重看教學嗎?」
var intro_done := false
var swift_count := 0                # 累積 ⚡神速(rt ≤ 1.5s)答對數
var difficulty := "normal"
var bosses_defeated: Dictionary = {} # region_id -> true(頭目擊倒,永久)

## 音量設定(線性 0.0–1.0;由 AudioManager 套用到音訊 bus)
var settings: Dictionary = {
	"vol_master": 0.9,
	"vol_music": 0.7,
	"vol_sfx": 1.0,
}

func _ready() -> void:
	load_save()

func get_volume(key: String) -> float:
	return clampf(float(settings.get(key, 1.0)), 0.0, 1.0)

func set_volume(key: String, v: float) -> void:
	settings[key] = clampf(v, 0.0, 1.0)
	save()

func star_of(id: String) -> int:
	return int(stars.get(id, 0))

func star_mult(id: String) -> float:
	return 1.0 + 0.08 * star_of(id)

func add_star(id: String, n: int) -> void:
	stars[id] = clampi(star_of(id) + n, 0, 5)

# ── XP / 等級(3.5:XP 主要來自答對,等級只用來解鎖區域)──

func xp_to_next(lv: int) -> int:
	return 60 + 40 * (lv - 1)   # Lv1→2 要 60,之後每級 +40

func add_xp(n: int) -> void:
	if level >= MAX_LEVEL:
		return
	xp += n
	while level < MAX_LEVEL and xp >= xp_to_next(level):
		xp -= xp_to_next(level)
		level += 1
		leveled_up.emit(level)

func region_unlocked(region: Dictionary) -> bool:
	return level >= int(region["lv"])

func diff() -> Dictionary:
	for d in DIFFICULTIES:
		if d["id"] == difficulty:
			return d
	return DIFFICULTIES[1]   # 預設中等

## 角色解鎖:職業由六軸主軸判定,全職業無鎖(六象限計劃書 §7:免費也完整)
func is_unlocked(_cls_def: Dictionary) -> bool:
	return true

# ── 昏倒/甦醒(C2)──

func faint_remaining(job_id: String) -> int:
	if not fainted.has(job_id):
		return 0
	return maxi(0, int(fainted[job_id]) - int(Time.get_unix_time_from_system()))

func is_fainted(job_id: String) -> bool:
	if faint_remaining(job_id) <= 0:
		fainted.erase(job_id)
		return false
	return true

func faint_job(job_id: String) -> void:
	if dev_mode:
		return   # DEV:不昏倒
	fainted[job_id] = int(Time.get_unix_time_from_system()) + FAINT_SECS
	save()

## 花橘子立即喚醒;成功回傳 true
func wake_job(job_id: String) -> bool:
	if not is_fainted(job_id) or orange_balance < WAKE_COST:
		return false
	orange_balance -= WAKE_COST
	fainted.erase(job_id)
	save()
	return true

# ── 地圖拾取(D2)──

func _roll_pick_date() -> void:
	var today := Time.get_date_string_from_system()
	if today != orange_pick_date:
		orange_pick_date = today
		orange_picked_today = 0

func orange_pick_left() -> int:
	_roll_pick_date()
	return maxi(0, ORANGE_PICK_CAP - orange_picked_today)

## 撿橘子;回傳實得數(0 = 今日額度用完)
func pick_orange(n: int) -> int:
	var got := mini(n, orange_pick_left())
	if got > 0:
		orange_picked_today += got
		orange_balance += got
		save()
	return got

func item_count(id: String) -> int:
	return int(items.get(id, 0))

func add_item(id: String, n: int = 1) -> void:
	items[id] = item_count(id) + n
	save()

func use_item(id: String) -> bool:
	if item_count(id) <= 0:
		return false
	items[id] = item_count(id) - 1
	save()
	return true

# ── 六象限 × 進化 ──

func axis_score(axis: String) -> float:
	return clampf(float(six_axis.get(axis, 0.0)), 0.0, 100.0)

func axis_sum() -> float:
	var s := 0.0
	for a in AXES:
		s += axis_score(a)
	return s

## 主軸 = 雷達最高軸(六軸皆可為職業,平手取表序)
func main_axis() -> String:
	var best := AXES[0]
	for a in AXES:
		if axis_score(a) > axis_score(best):
			best = a
	return best

func class_by_id(job_id: String) -> Dictionary:
	for c in CLASSES:
		if String(c["id"]) == job_id:
			return c
	return {}

func job_unlocked(job_id: String) -> bool:
	if dev_mode:
		return true
	var c := class_by_id(job_id)
	if c.is_empty():
		return false
	if String(c["axis"]) == main_axis():
		return true
	return axis_score(String(c["axis"])) >= JOB_UNLOCK_SCORE

## 目前職業定義:dev 覆寫 > 玩家選擇(需已解鎖)> 主軸判定
func current_class() -> Dictionary:
	if dev_mode and dev_job != "":
		var d := class_by_id(dev_job)
		if not d.is_empty():
			return d
	if chosen_job != "" and job_unlocked(chosen_job):
		var p := class_by_id(chosen_job)
		if not p.is_empty():
			return p
	var axis := main_axis()
	for c in CLASSES:
		if String(c["axis"]) == axis:
			return c
	return CLASSES[0]

## 進化階:-1=蛋(未孵化)/ 0=史萊姆 / 1=幼獸 / 2=立行 / 3=人形
func evo_stage() -> int:
	if dev_mode and dev_stage >= -1:
		return clampi(dev_stage, -1, 3)
	if not hatched and not dev_mode:
		return -1
	var s := axis_sum()
	var stage := 0
	for t in EVO_THRESHOLDS:
		if s >= float(t):
			stage += 1
	return stage

func evo_next_threshold() -> int:
	var stage := evo_stage()
	if stage < 0:
		return HATCH_COST
	if stage >= EVO_THRESHOLDS.size():
		return 600
	return EVO_THRESHOLDS[stage]

func can_hatch() -> bool:
	return not hatched and orange_balance >= HATCH_COST

func hatch() -> bool:
	if not can_hatch():
		return false
	orange_balance -= HATCH_COST
	hatched = true
	save()
	return true

## 五行調和:六軸皆 ≥60 → 彩虹隱藏形態
func harmony_unlocked() -> bool:
	if dev_mode:
		return true
	for a in AXES:
		if axis_score(a) < 60.0:
			return false
	return true

## 進化素材路徑(批A 海報切圖;遊俠終階 = #21 彩虹調和,一圖兩用)
func capy_sprite(job: String, stage: int) -> String:
	if stage <= -1:
		return "res://assets/characters/pixel/capy_egg_base.png"
	if stage == 0:
		return "res://assets/characters/pixel/capy_s0_slime_base.png"
	if stage >= 3 and job == "ranger":
		return "res://assets/characters/pixel/capy_s3_harmony_card.png"
	return "res://assets/characters/pixel/capy_s%d_%s_base.png" % [clampi(stage, 1, 3), job]

## 目前形態的立繪路徑
func current_sprite() -> String:
	return capy_sprite(String(current_class()["id"]), evo_stage())

## 六軸 → 戰鬥屬性種子(視覺計劃書 §2)
func axis_seeds() -> Dictionary:
	return {
		"atk_mult": 1.0 + axis_score("challenge") / 100.0 * 0.25
			+ axis_score("exploration") / 100.0 * 0.10,
		"skill_mult": 1.0 + axis_score("voice") / 100.0 * 0.30,
		"mp_mult": 1.0 + axis_score("culture") / 100.0 * 0.50,
		"max_hp": 100.0 + axis_score("consistency") * 0.2,
	}

# ── 進度(言語泉亮度)──

func collected_count() -> int:
	var n := 0
	for id in stars:
		if int(stars[id]) >= 1:
			n += 1
	return n

func total_stars() -> int:
	var n := 0
	for id in stars:
		n += int(stars[id])
	return n

func fountain_ratio() -> float:
	return clampf(float(collected_count()) / float(TOTAL_CARDS), 0.0, 1.0)

func save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({
			"stars": stars,
			"xp": xp,
			"level": level,
			"deck_config": deck_config,
			"stolen_history": stolen_history,
			"tutorial_done": tutorial_done,
			"tutorial_ask_off": tutorial_ask_off,
			"intro_done": intro_done,
			"swift_count": swift_count,
			"difficulty": difficulty,
			"bosses_defeated": bosses_defeated,
			"fainted": fainted,
			"items": items,
			"treasures_found": treasures_found,
			"orange_pick_date": orange_pick_date,
			"orange_picked_today": orange_picked_today,
			"settings": settings,
			"profile": {
				"six_axis": six_axis,
				"orange_balance": orange_balance,
				"orange_pending": orange_pending,
				"hatched": hatched,
				"dev_mode": dev_mode,
				"dev_job": dev_job,
				"dev_stage": dev_stage,
				"chosen_job": chosen_job,
			},
		}))

func load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		stars = parsed.get("stars", {})
		xp = int(parsed.get("xp", 0))
		level = int(parsed.get("level", 1))
		deck_config = parsed.get("deck_config", [])
		stolen_history = parsed.get("stolen_history", {})
		tutorial_done = bool(parsed.get("tutorial_done", false))
		tutorial_ask_off = bool(parsed.get("tutorial_ask_off", false))
		intro_done = bool(parsed.get("intro_done", false))
		swift_count = int(parsed.get("swift_count", 0))
		difficulty = String(parsed.get("difficulty", "normal"))
		bosses_defeated = parsed.get("bosses_defeated", {})
		fainted = parsed.get("fainted", {})
		items = parsed.get("items", {})
		treasures_found = parsed.get("treasures_found", {})
		orange_pick_date = String(parsed.get("orange_pick_date", ""))
		orange_picked_today = int(parsed.get("orange_picked_today", 0))
		var s = parsed.get("settings", {})
		if s is Dictionary:
			for k in settings:
				if s.has(k):
					settings[k] = clampf(float(s[k]), 0.0, 1.0)
		_apply_profile(parsed.get("profile", {}))
	_load_profile_json()

## App 匯出的 profile.json 優先(正式版由 App bridge 注入;Alpha 手動放檔)
const PROFILE_PATH := "user://profile.json"

func _load_profile_json() -> void:
	if not FileAccess.file_exists(PROFILE_PATH):
		return
	var f := FileAccess.open(PROFILE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		_apply_profile(parsed)

func _apply_profile(p) -> void:
	if not (p is Dictionary):
		return
	var ax = p.get("six_axis", {})
	if ax is Dictionary:
		for a in AXES:
			if ax.has(a):
				six_axis[a] = clampf(float(ax[a]), 0.0, 100.0)
	if p.has("orange_balance"):
		orange_balance = maxi(0, int(p["orange_balance"]))
	if p.has("orange_pending"):
		orange_pending = maxi(0, int(p["orange_pending"]))
	if p.has("hatched"):
		hatched = bool(p["hatched"])
	if p.has("dev_mode"):
		dev_mode = bool(p["dev_mode"])
	if p.has("dev_job"):
		dev_job = String(p["dev_job"])
	if p.has("dev_stage"):
		dev_stage = int(p["dev_stage"])
	if p.has("chosen_job"):
		chosen_job = String(p["chosen_job"])
