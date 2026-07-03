# 水豚村奇遇記 ── 視覺元素計劃書 v2.1(Retro 16-bit Pixel-Art × 六象限 × 橘子系統)

> 基準圖:`assets/styleguide/capybara_dex_poster.png`(CAPYBARA DEX,2400×1792)。
> 系統基準:[六象限+橘子計劃書](https://r2.aicolab.cc/docs/six-axis-orange-game-plan.html)
> (CapybaraProfileService / OrangeService,App 端已上線)。
> 已定案:6 職業+進化 / **進化掛六軸總和(非玩家等級)** / UI 米紙+場景夜幕 /
> 戰鬥動畫 sprite sheet / 地圖行走=通用旅人+程式染色 / #21=五行調和隱藏形態。
> 本文件取代 `ART_STYLE.md`;`CHARACTER_PORTRAIT_PROMPTS.md` 作廢。

---

## 1. 風格聖經 v2

### 生成 prompt 共同前綴
retro 16-bit pixel art、SNES/GB 圖鑑風、limited palette、dithering 陰影、crisp 1px outline;
角色 = chibi 水豚(圓身、水豚耳鼻)。
**負面詞**:photorealistic, 3D render, hand-drawn illustration, smooth gradients, anti-aliasing, blurry。

### 調色(混合基調)
| 層 | 基調 | 色 |
|---|---|---|
| UI/選單/卡片/圖鑑 | 奶油米紙復古印刷 | 底 #FBF3E4、深棕 #4a3b2a 框字、細格線 |
| 戰鬥/地圖/村莊場景 | 夜幕+冷暖對比(遺忘之霧) | 夜幕 #241f38、暖橘 #ffb85c、霧藍灰 |
| 職業色 | **鎖定 App `Color+Theme` 六軸色** | 見 §2 表 |

### Godot 技術規則
- `default_texture_filter = nearest`(像素銳利)、整數倍縮放
- `pixel_8bit.tres` 保留骨架,出米紙變體(UI 層)
- 角色檔名對齊 App 出圖規格:`capy_{stage}_{job}_base.png`

---

## 2. 六軸 × 五行 × 職業 × 視覺(核心對照表)

| 軸 | 五行 | 色 | 職業 | 海報格 | 戰鬥屬性種子(草案) |
|---|---|---|---|---|---|
| 🎤 voice 開口度 | 火 | #FF7F7F | 吟遊詩人 bard | #04/10/16 | 技能傷害倍率 |
| 🐹 vocabulary 詞彙胃口 | 土 | #98D9C2 | 賢者 sage | #05/11/17 | 干擾選項數↓/題池深度 |
| 💜 culture 文化沉浸 | 水 | #FF9AAE | 偶像 idol | #06/12/18 | MP 獲得速率 |
| 🎮 challenge 闖關魂 | 金 | #87CEEB | 騎士 knight | #07/13/19 | 基礎攻擊力 |
| 🔥 consistency 持之以恆 | 木 | #FFB347 | 武僧 monk | #08/14/20 | HP 上限/續航 |
| 🗺️ exploration 探索廣度 | 彩 | #E6E6FA | 遊俠 ranger | #09/15/**21** | 全屬性小加成 |

- **職業判定 = 雷達最高軸**(App 同規則,exploration 不列主稱號排序但可當職業)。
- 遊俠無獨立階3:**探索軸終階 = #21 彩虹五行調和**(六色光環全才),
  同時是「六軸皆 ≥60」全才玩家的隱藏形態 → 一圖兩用,與 App 文件 §5.2 一致。
- 技能草案(待實測調整):騎士怒擊×3(承戰士)/ 遊俠瞬影閃避(承刺客)/
  賢者時間漣漪+5s(承法師)/ 詩人安可(答錯 combo 不歸零一次)/
  武僧封印(對手引信 +1.5s)/ 偶像應援(3 題內 MP ×2)。

---

## 3. 進化與成長機制(對齊 App,取代舊「玩家等級進化」案)

### 3.1 進化階層:由六軸總和(0–600)驅動
| 階 | 形態 | 門檻 | 素材 |
|---|---|---|---|
| 🔒 | 蛋(+進度條) | 橘子 < 30 未解鎖 | capy_egg / capy_egg_crack |
| 階0 | 史萊姆水豚 | 0–119 | capy_s0_slime(+bubble 變體) |
| 階1 | 幼獸 | 120–299 | capy_s1_{job} ×6 |
| 階2 | 立行 | 300–479 | capy_s2_{job} ×6 |
| 階3 | 人形・水豚使 | 480–600 | capy_s3_{job} ×5 + harmony |

- **橘子 🍊 = 首次解鎖鑰匙(30 顆孵蛋)+ 遊戲幣**;六軸總和 = 之後進化。
- 遊戲內既有 XP/等級**保留但降格**:只管地圖區域解鎖(村莊信賴度),不再管形態。
- 活躍衰退(decayFloor 0.6)→ 角色**發光/黯淡**狀態:活躍=微光 shader,
  久未回=去飽和+「待喚醒」文案(療癒調性,不懲罰)。

### 3.2 資料橋樑(Godot 端新增)
- `game_state.gd` 新增 `profile = {six_axis:{...}, orange_balance, orange_pending, main_axis}`
- Alpha standalone:讀 `user://profile.json`(App 匯出格式)+ 設定頁藏**除錯滑桿**模擬六軸;
  正式版由 App bridge 注入。戰鬥內學習行為照舊寫 stars/SRS,不重複計軸(App 是唯一量測源)。
- 開場流程改寫:村長給**蛋** → 橘子 ≥30 孵化(#02→#03 史萊姆)→ 主軸判定職業幼獸登場。
  選角畫面改為「我的水豚」狀態頁(雷達+進化進度),不再自由選職業。

---

## 4. 視覺元素全盤點(現況 → v2 動作)

| 元素 | v2 動作 | 來源/批次 |
|---|---|---|
| 角色 22 張(蛋~s3+調和) | ✅ 已完成:海報切圖去背 → `assets/characters/pixel/` | 批A(0 token) |
| 圖鑑 dex_screen(新) | 21 格海報式圖鑑+未解鎖剪影;村莊告示板旁入口 | 程式+批A素材 |
| 六軸雷達圖(新) | 像素風六邊形雷達,職業色頂點;「我的水豚」頁主視覺 | 程式繪製(0 token) |
| 橘子計數/結算 UI(新) | 🍊 像素圖示+餘額/待結算 pending 顯示 | 批D icon sheet |
| 進化進度條(新) | 「離下一階還差 N」大型養成條(App 文件 §6 建議) | 批D 框件 |
| 設定/Config | 米紙印刷風 reskin;emoji 全換像素圖示;+六軸除錯滑桿 | 批D |
| 村莊 Hub 背景 | 像素重繪:夜色廣場+言語泉 | 批B |
| 戰鬥背景 | 像素重繪:寶可夢構圖、夜幕平原+霧、雙站位平台 | 批B |
| 關卡地圖(區1) | 像素俯視重繪(SNES RPG tile 感) | 批B |
| 開場/標題背景 | 像素重繪 | 批B |
| 敵人 ×5 | 像素重繪(年糕史萊姆/冷湯怪/棉被妖/年糕大王/泡菜魔王) | 批C |
| 卡框/卡背/按鈕/面板 | 米紙像素框(九宮格) | 批D |
| 戰鬥 sprite sheet | 職業獨有攻擊(見下表),¾ 背側 | 批E |
| 地圖行走小人 | 通用旅人 3 條(下/上/側)+程式染職業色 | 批F(3 張) |
| 音訊 | 不動 | — |

### 職業獨有攻擊演出(sheet + 程式粒子疊加)
| 職業 | sheet 動作 | 疊加特效(0 token) |
|---|---|---|
| 騎士 | 拔劍前衝斬 | 天藍劍光弧 |
| 遊俠 | 後跳拉弓 | 薰衣草殘影+箭軌 |
| 賢者 | 翻書詠唱 | 薄荷符文上升 |
| 詩人 | 持麥高歌 | 珊瑚紅音符波 |
| 武僧 | 結印掌打 | 橘色佛珠環符印 |
| 偶像 | 揮光棒 wink | 粉星星+舞台掃光 |

五行相剋(火→金→木→土→水→火)保留為 P2 關卡屬性設計掛點(對敵人屬性加成)。

---

## 5. 生成批次計畫

| 批 | 內容 | 張數 | 狀態 |
|---|---|---|---|
| **A** | 海報切圖/去背/歸檔(22 sprites + 21 cells + 預覽表) | 0 token | ✅ 完成 |
| **B** | 場景 4:戰鬥背景/村莊 Hub/區1 俯視地圖/標題背景 | 4 | ✅ 完成(已接線) |
| **C** | 敵人 5(像素 front,生成後本地去背) | 5 | ✅ 完成(已接線) |
| **D** | UI kit:卡框、卡背、米紙九宮格面板+按鈕、16×16 icon sheet(含🍊) | 4 | ✅ 完成(icons 已接線) |
| **E1** | 戰鬥 sheet・階2 六職業(idle2+attack4+hurt2 一條/職業) | 6 | ✅ 完成(已接 AnimatedSprite2D) |
| **E2a** | 戰鬥 sheet・階1 幼獸六職業(半直立坐姿) | 6 | ✅ 完成 |
| **E2b** | 戰鬥 sheet・階3 人形六職業(遊俠=彩虹調和) | 6 | 待生成(最後一批) |
| **F** | 灰斗篷直立旅人行走 3 條 | 1 | ✅ 完成(已接地圖) |

規則:每批附海報為 style reference、負面詞固定、生成後本地去背歸檔、你驗收再下一批。

## 6. 程式改動清單

1. `game_state.gd`:CLASSES 改 6 職業(id: bard/sage/idol/knight/monk/ranger)、
   profile 欄位+進化門檻+主軸判定、存檔遷移(warrior→knight, assassin→ranger, mage→sage)
2. 新 `dex_screen`、新「我的水豚」狀態頁(雷達+進度);`village_hub.gd` 加入口
3. `battle_controller.gd`/`attack_director.gd`:AnimatedSprite2D 接 sheet、職業特效分支、六軸屬性種子
4. `intro_screen.gd`/`tutorial_overlay.gd`:蛋→孵化→主軸職業流程
5. 主題米紙變體、nearest filter、發光/黯淡 shader
6. 舊手繪素材移 `assets/legacy/`

## 7. 連動舊缺口(GAME_DESIGN_AUDIT 仍有效)
發音音檔(P1d)、SRS(P1e)、遙測(P1f)照舊排程;emoji→像素圖示(P1g)併入批D;
中韓像素字型(P1h)與批D同週。橘子「隔日 07:00 結算+對半衰退」照搬 App 規則,
在遊戲端做成回訪簽到演出(P2)。
