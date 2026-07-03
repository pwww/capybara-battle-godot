# 水豚韓文對戰 ── Godot 4 專案骨架

HTML 原型的完整移植:答題攻擊、搶卡/奪回、攻擊演出(計時凍結)、星級成長(本地存檔)。
全部 UI 以程式建構 + 色塊佔位,目的是先在實機凍結規格,再進素材。

## 開啟方式

1. 安裝 [Godot 4.3+](https://godotengine.org)(標準版即可,不需 .NET)
2. Project Manager → Import → 選 `project.godot` → 開啟後直接按 ▶ 執行

## 結構

```
scenes/main.tscn               入口(畫面路由)
scripts/
  game_state.gd    autoload   角色定義、主題色、星級存檔(user://save.json)
  vocab_db.gd      autoload   載入 data/topik_ch1.json、干擾選項生成
  main.gd                     選角 → 戰鬥 → 結算 路由
  character_select.gd         選角畫面
  battle_controller.gd        ★ 核心:回合狀態機、計時、答題、搶卡
  attack_director.gd          ★ 攻擊演出(蓄力→光彈→命中,anim_lock 凍結計時)
data/topik_ch1.json           50 字 free_onboarding + 全 831 字干擾池
assets/ audio/                空資料夾,素材進場點
```

## 數值(與原型一致,集中在 battle_controller.gd 頂部與 GameState.CLASSES)

- 雙方 HP 100,全局 180 秒
- 我方回合 10/10/15s(戰士/刺客/法師),對方回合 10s、引信 2.5–4.0s
- 速度加成 ≤1.5s ×1.5、≤3s ×1.25;combo +10%/段(上限 ×2);同主題連鎖 +5%
- 星級 0–5,每星 +8% 攻擊;答錯 −1 星 + 卡被搶 + 挨 6;引信燒完挨 7;反擊失誤挨 10
- 回合時間到 = 換邊(無懲罰)

## 正式素材進場點(已留註解標記「正式版」)

| 位置 | 替換內容 |
|---|---|
| `_make_avatar()` | ColorRect → Sprite2D/TextureRect(idle/charge/attack/hurt 各態) |
| `attack_director.gd` | Tween 佔位 → AnimationPlayer 時間軸 + GPUParticles2D 光彈 |
| `_render_card()` 註解 | 翻卡播 `card["audio"]`(R2 manifest 音檔) |
| `result_screen.gd` 註解 | 複習列表點擊播例句音檔 |
| `character_select.gd` | Button 文字卡 → 美術立繪卡 |

## 匯出

- iOS:Project → Export → iOS(需 Mac + Xcode;用既有 Organization 憑證)
- Android:Export → Android(需 Android SDK + debug keystore)
- 中文/韓文字型:預設字型可顯示,正式版建議放 Noto Sans TC + Noto Sans KR 進 `assets/ui/`
  並建立 Theme 指定,避免低階 Android 機種缺字

## 已知骨架限制(刻意留白)

- 無音效/BGM 掛載(等素材)
- 對手 AI 無難度分級(引信固定 2.5–4s)
- 星級存檔僅 stars,FSRS 間隔欄位留給 v2
