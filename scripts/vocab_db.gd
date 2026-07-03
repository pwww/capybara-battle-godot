extends Node
## VocabDB ── 單字資料庫(autoload)
## 載入章節 JSON,提供卡片清單與選擇題干擾項生成。

var cards: Array = []          # 本章 50 字
var pools: Dictionary = {}     # 詞性 -> [{m, t}, ...](全 831 字字義池)

func _ready() -> void:
	var f := FileAccess.open("res://data/topik_ch1.json", FileAccess.READ)
	if f == null:
		push_error("VocabDB: 找不到 data/topik_ch1.json")
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if parsed == null:
		push_error("VocabDB: JSON 解析失敗")
		return
	cards = parsed["cards"]
	pools = parsed["pools"]
	print("VocabDB ready: %d cards" % cards.size())

## 產生 n 個選項(含正解),干擾項取同詞性,同主題優先。回傳洗牌後的字義陣列。
func build_options(card: Dictionary, n: int) -> Array:
	var pool: Array = pools.get(card["p"], [])
	var same_theme: Array = []
	var rest: Array = []
	for x in pool:
		if x["m"] == card["m"]:
			continue
		if x["t"] == card["t"]:
			same_theme.append(x["m"])
		else:
			rest.append(x["m"])
	same_theme.shuffle()
	rest.shuffle()
	var distractors: Array = same_theme + rest
	var opts: Array = [card["m"]]
	for i in range(min(n - 1, distractors.size())):
		opts.append(distractors[i])
	opts.shuffle()
	return opts

## 反向出題(B1):產生 n 個「韓文」選項(含正解)。干擾項取本章卡,同主題/同詞性優先。
func build_options_kr(card: Dictionary, n: int) -> Array:
	var same: Array = []
	var rest: Array = []
	for c in cards:
		if String(c["w"]) == String(card["w"]):
			continue
		if String(c["t"]) == String(card["t"]) or String(c["p"]) == String(card["p"]):
			same.append(String(c["w"]))
		else:
			rest.append(String(c["w"]))
	same.shuffle()
	rest.shuffle()
	var distractors: Array = same + rest
	var opts: Array = [String(card["w"])]
	for i in range(min(n - 1, distractors.size())):
		opts.append(distractors[i])
	opts.shuffle()
	return opts

func shuffled_deck() -> Array:
	var d := cards.duplicate()
	d.shuffle()
	return d

## 依 id 取卡(deck 配置用),洗牌後回傳
func cards_by_ids(ids: Array) -> Array:
	var want: Dictionary = {}
	for id in ids:
		want[String(id)] = true
	var d: Array = []
	for c in cards:
		if want.has(String(c["id"])):
			d.append(c)
	if d.size() < 8:   # 配置壞掉就退回全卡池
		return shuffled_deck()
	d.shuffle()
	return d

## 區域主題卡池(3.2:怪物攜帶的卡 = 該區域 theme_group 的字)
## 主題字優先,不足 min_size 用其他主題隨機補滿(避免十來張卡一直循環)
func deck_for_theme(theme: String, min_size: int = 30) -> Array:
	if theme.is_empty():
		return shuffled_deck()
	var d: Array = []
	var rest: Array = []
	for c in cards:
		if String(c["t"]) == theme:
			d.append(c)
		else:
			rest.append(c)
	rest.shuffle()
	while d.size() < min_size and not rest.is_empty():
		d.append(rest.pop_back())
	d.shuffle()
	return d
