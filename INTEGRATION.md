# App ↔ 遊戲整合介面(Mac mini 主線整合用)

> 工作流:MacBook(MCP 開發)→ git push → Mac mini(App 主線)pull 整合。
> 遊戲是《水豚學韓文》App 的內嵌 Godot 模組;App 是六象限/橘子資料的**唯一量測源**。

## 1. App → 遊戲:profile.json(六象限 + 橘子)

寫入路徑:`user://profile.json`(Godot user 目錄)。遊戲啟動時讀取,**覆蓋**本地模擬值。

```json
{
  "six_axis": {
    "voice": 42, "vocabulary": 63, "culture": 28,
    "challenge": 51, "consistency": 37, "exploration": 19
  },
  "orange_balance": 47,
  "orange_pending": 12,
  "hatched": true
}
```

- 六軸 0–100;職業 = 最高軸,進化階 = 總和(120/300/480)。
- 遊戲內會消費 orange_balance(補血 1、甦醒 5、孵蛋 30),消費結果存於遊戲存檔
  `user://save.json` 的 `profile` 區塊 → **App 回收時以遊戲端餘額為準做對帳**。

## 2. App → 遊戲:inbox.json(解鎖通知)

App 有新學習資料/解鎖時寫入 `user://inbox.json`;玩家回到村莊畫面時彈通知橫幅,顯示後遊戲**自動刪檔**。

```json
{ "message": "你昨天學會了 12 個新單字!", "unlocks": ["新卡包:市場篇", "偶像水豚"] }
```

## 3. 遊戲 → App:save.json 可讀欄位

`user://save.json` 內 App 可關心的欄位:`stars`(word_id → 0–5,SRS 素材)、
`profile.orange_balance`(消費後餘額)、`bosses_defeated`、`level/xp`、`fainted`。

## 4. 素材資料夾約定

| 路徑 | 內容 |
|---|---|
| `assets/characters/pixel/` | 角色立繪 `capy_{stage}_{job}_base.png`(與 App 出圖規格同名) |
| `assets/characters/pixel/sheets/` | 戰鬥動畫 `capy_s{1-3}_{job}_battle.png`(8 幀橫條) |
| `assets/dex/cells/` | 圖鑑 21 格原始裁切 |
| `assets/unsorted/` | Higgsfield 下載暫存(處理後歸檔,可清) |
| `assets/legacy/` | 舊版素材備份(可整批刪除瘦身) |
| `assets/styleguide/` | 風格基準海報 + 各批次預覽表 |

## 5. 文件索引

- `VISUAL_PLAN_PIXEL.md` ── 視覺改版計劃(批次狀態)
- `GAMEPLAY_PLAN_V3.md` ── 遊戲性設計 v3(B/C/D 衝刺包)
- `GAME_CONTEXT.md` ── 世界觀基準(v1,部分機制已被 V3 取代)
