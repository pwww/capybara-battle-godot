class_name UiIcons
## UiIcons ── 像素圖示工具(批D icon sheet,取代 emoji,P1g)
## 用法:btn.icon = UiIcons.tex("orange") / box.add_child(UiIcons.icon_rect("orange"))

const DIR := "res://assets/ui/icons/"

## 職業 id → 技能鈕圖示
const JOB_ICON := {
	"knight": "sword", "ranger": "arrow", "sage": "book",
	"bard": "note", "idol": "heart", "monk": "lock",
}

static func tex(name: String) -> Texture2D:
	var p := DIR + "icon_%s.png" % name
	if ResourceLoader.exists(p):
		return load(p)
	return null

static func icon_rect(name: String, px: float = 28.0) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex(name)
	t.custom_minimum_size = Vector2(px, px)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

static func job_icon(job_id: String) -> Texture2D:
	return tex(String(JOB_ICON.get(job_id, "star")))

# ── 米紙印刷風(批D)共用樣式 ──

const PAPER := Color("FBF3E4")
const INK := Color("4a3b2a")
const INK_SOFT := Color("8a7a63")
const ORANGE := Color("e8963c")
const VIOLET := Color("9b6fd4")

const BTN_FRAME := "res://assets/ui/button_frame.png"
const PANEL_FRAME := "res://assets/ui/panel_frame.png"

## 米紙按鈕:通用框材質 + 墨字(戰鬥/單字本/設定共用)
static func paper_button(b: Button) -> void:
	if ResourceLoader.exists(BTN_FRAME):
		var t: Texture2D = load(BTN_FRAME)
		for state in ["normal", "hover", "pressed", "disabled"]:
			var sbt := StyleBoxTexture.new()
			sbt.texture = t
			sbt.texture_margin_left = 24.0
			sbt.texture_margin_right = 24.0
			sbt.texture_margin_top = 24.0
			sbt.texture_margin_bottom = 24.0
			if state == "pressed":
				sbt.modulate_color = Color(0.82, 0.78, 0.70)
			elif state == "disabled":
				sbt.modulate_color = Color(0.62, 0.60, 0.55)
			b.add_theme_stylebox_override(state, sbt)
	b.add_theme_color_override("font_color", INK)
	b.add_theme_color_override("font_hover_color", Color("2e2317"))
	b.add_theme_color_override("font_pressed_color", Color("2e2317"))
	b.add_theme_color_override("font_focus_color", INK)
	b.add_theme_color_override("font_disabled_color", Color(0.29, 0.23, 0.16, 0.55))

## 告示板面板:木框紙面材質
static func board_panel(p: PanelContainer) -> void:
	if not ResourceLoader.exists(PANEL_FRAME):
		return
	var sbt := StyleBoxTexture.new()
	sbt.texture = load(PANEL_FRAME)
	for side in ["left", "right", "top", "bottom"]:
		sbt.set("texture_margin_" + side, 44.0)   # 木框厚度 ~40px + 釘子
		sbt.set("content_margin_" + side, 56.0)   # 內容落在紙面內
	p.add_theme_stylebox_override("panel", sbt)
