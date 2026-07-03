# Higgsfield 素材生成紀錄 ── job → 檔案對照表

> 沙箱無法直接下載 CDN 檔案。整批完成後,從 Higgsfield(或下方 rawUrl)下載,
> 依「目標路徑」放進專案,檔名照表。去背版以 remove_background job 為準。

## P1 風格錨點(已完成 ✅)

| job_id | 素材 | 目標路徑 |
|---|---|---|
| 0f6aebec-9a87-46aa-b1d6-119d00fede3f | 戰鬥背景・村口平原(寶可夢構圖) | assets/bg/battle_plains.png |
| 6930fef2-3822-4879-9e98-aec6f996cb9f | 戰士水豚・戰鬥背影 | assets/characters/warrior_back.png(需去背) |
| 0aca5e07-dae0-4223-bcc0-75fc78a10842 | 年糕史萊姆 | assets/enemies/slime_tteok.png(需去背) |
| 9c03d108-6976-467f-bf8f-0fbf9660a109 | 單字卡卡框(正面) | assets/ui/card_front.png |

## P2 批(生成中)

| job_id | 素材 | 目標路徑 |
|---|---|---|
| bb944476-ff0d-4966-a099-f94342d19763 | 村莊 Hub 廣場(言語泉) | assets/bg/village_hub.png |
| ead2d273-551f-4866-a78e-2183a4f3c2a7 | 冷湯怪 | assets/enemies/cold_soup.png(需去背) |
| 8bdfaf10-bf7e-437e-b1f8-23315a8f9632 | 棉被妖 | assets/enemies/blanket_ghost.png(需去背) |
| 6c33b25f-f68c-4d63-8fc5-f5ecd0d22b95 | 👑 年糕大王(區域頭目) | assets/enemies/boss_tteok_king.png(需去背) |
| 12654e6d-825d-4b9e-a7f6-cb070bfbd61b | 泡菜魔王(最終 Boss) | assets/enemies/boss_kimchi_lord.png(需去背) |
| af02ece2-068e-47a1-8d74-e04ae623c7e1 | 戰士水豚・正面立繪 | assets/characters/warrior_front.png(需去背) |
| 927f8a80-1920-4d13-947b-280481ad9d86 | 村長水豚(溫泉桶) | assets/characters/elder.png(需去背) |
| f004e9c0-c0b6-4dcc-b62a-4ab291df2921 | 卡背 | assets/ui/card_back.png |

## 音效/音樂批(已完成 ✅)

| job_id | 素材 | 目標路徑 |
|---|---|---|
| 78ec75da-3d50-447b-9e2e-ba754e47e29e | 答對鈴聲 | audio/sfx/correct.mp3 |
| c28cc6dc-b72c-4ee1-9e53-514045eaece5 | 答錯低音 | audio/sfx/wrong.mp3 |
| e663ebbe-6f7b-47cf-913a-ef1cbf635403 | 卡片翻飛 | audio/sfx/card_flip.mp3 |
| 9e21bc43-513c-45bb-84ec-06a79a47f6b2 | 攻擊命中 | audio/sfx/hit.mp3 |
| 7d52404f-422a-4ba2-a5b7-8bdc078a1ba5 | 勝利小調 ✅ | audio/sfx/victory.mp3 |
| 2986930e-0941-49f4-8b79-52432abbe34d | 村莊 BGM(60s loop)✅(m4a→mp3 已轉檔) | audio/bgm/village.mp3 |
| 9a67a76e-5435-453c-b74e-9a31882e13f1 | 戰鬥 BGM(60s loop) | audio/bgm/battle.mp3 |

## 第二輪下載清單(丟 assets/unsorted/ 我來歸檔)

上次漏掉的 4 個(已完成):

| job_id | 素材 | 目標路徑 |
|---|---|---|
| 6c33b25f-f68c-4d63-8fc5-f5ecd0d22b95 | 👑 年糕大王(原圖) | assets/enemies/boss_tteok_king_raw.png |
| 12654e6d-825d-4b9e-a7f6-cb070bfbd61b | 泡菜魔王(原圖) | assets/enemies/boss_kimchi_lord_raw.png |
| 7d52404f-422a-4ba2-a5b7-8bdc078a1ba5 | 勝利小調 | audio/sfx/victory.mp3 |
| 2986930e-0941-49f4-8b79-52432abbe34d | 村莊 BGM | audio/bgm/village.m4a |

去背版(processing,以這批為遊戲實際用圖):

| 去背 job_id | 素材 | 目標路徑 |
|---|---|---|
| 1b5952b5-3173-4f14-9c73-8487d0a80f48 | 戰士背影 | assets/characters/warrior_back.png |
| 02af959f-6f0d-4944-9dcc-c10085cb403e | 戰士正面 | assets/characters/warrior_front.png |
| a97ef22f-34c7-4ede-9fdf-56ea82a10f63 | 村長 | assets/characters/elder.png |
| aaf7ec73-3133-4b19-9533-200dc7a46f9a | 年糕史萊姆 | assets/enemies/slime_tteok.png |
| fb6f81f7-af93-426f-a9a2-d44f6a28d7be | 冷湯怪 | assets/enemies/cold_soup.png |
| 4fcd6bea-b1ab-4b69-9059-47bce08ba010 | 棉被妖 | assets/enemies/blanket_ghost.png |
| 47f3d63a-cd8f-4dc5-93fa-3dee9cb0b94a | 年糕大王 | assets/enemies/boss_tteok_king.png |
| 5bc511b9-2609-415b-a934-a51a1baff6ff | 泡菜魔王 | assets/enemies/boss_kimchi_lord.png |

## P3 批:UI 純框 + 俯視地圖(生成中)

| job_id | 素材 | 目標路徑 |
|---|---|---|
| 18857213-837a-4024-add3-0bd531abd91d | 卡框・純框版(無內容,九宮格用) | assets/ui/card_frame.png |
| ab234ce1-056f-45cf-be5b-64e841304781 | 木質按鈕框(空白) | assets/ui/button_frame.png |
| cdb04257-aaf8-41c9-9f6d-9088ee3f6d22 | 對話面板框(空白) | assets/ui/panel_frame.png |
| 12e76695-a5e5-4129-b084-371c4368e3f7 | 俯視世界地圖・村口平原 | assets/bg/map_plains.png |

~~仍缺(上一輪):勝利小調 7d52404f → audio/sfx/victory.mp3;村莊 BGM 2986930e~~ ✅ 已全部歸檔

## ⬇ P4 最終下載清單(全部完成,丟 assets/unsorted/ 我來歸檔)

| job_id(下載這個) | 素材 | 目標路徑 |
|---|---|---|
| 31afd715-d4d6-4655-8fad-6431c9506947 | 走路・下(去背) | assets/characters/walk_down.png |
| c2c4ba0c-fd9a-4074-acb1-f2cf127e720b | 走路・上(去背) | assets/characters/walk_up.png |
| 1bf50f5c-8b66-4b9a-a1b0-fda3c88ecc0d | 走路・側(去背) | assets/characters/walk_side.png |
| 69b40bc8-aad8-4175-8173-f2ebb93dd8ed | 戰士・攻擊姿勢(去背) | assets/characters/warrior_attack.png |
| dd27adf5-f9d5-4fc5-be9e-ff1dacd26be3 | 戰士・受擊姿勢(去背) | assets/characters/warrior_hurt.png |
| 7107c539-ff83-4b78-8a9a-b51d1d67521d | 松樹(去背) | assets/props/tree.png |
| cf79f911-d821-4043-92a2-21c12ac6a1a4 | 岩石群(去背) | assets/props/rocks.png |
| 6530d61e-36d6-4618-ae4d-2e5b31883949 | 池塘(去背) | assets/props/pond.png |
| 6e2cf5bd-36eb-4ffe-9725-26c1c206c497 | 柵欄段(去背) | assets/props/fence.png |
| fa3bd78d-a10e-496b-8af1-b5f3a7313aeb | 村門(去背) | assets/props/gate.png |
| 4208b9c0-6a38-4998-97e2-0a1b8a89ff55 | 草地無縫 tile(原圖即可) | assets/tiles/grass.png |
| af367ece-1a95-4e55-84da-7e57fd6ea619 | 土徑無縫 tile(原圖即可) | assets/tiles/dirt.png |

~~仍缺:勝利小調 7d52404f → audio/sfx/victory.mp3;村莊 BGM 2986930e~~ ✅ 已全部歸檔

## P4 批:走路動畫 + tile 元素(生成紀錄)

走路條(完成後我會先送去背,下載「去背版」):

| job_id | 素材 | 目標路徑 |
|---|---|---|
| 1ab1e1e3-dcf4-46e5-8636-010b3ed35981 | 走路・面向下(3 幀條) | assets/characters/walk_down.png(需去背) |
| cf863560-bd15-4743-a3af-6f1b891e754a | 走路・面向上(3 幀條) | assets/characters/walk_up.png(需去背) |
| 8a1a5973-e508-454a-9f75-822878484ff9 | 走路・側面(3 幀條,左=程式翻面) | assets/characters/walk_side.png(需去背) |

戰鬥姿勢(完成後我會送去背):

| job_id | 素材 | 目標路徑 |
|---|---|---|
| 0efaa5cc-39f4-4613-802c-389e6247a08b | 戰士・攻擊姿勢(背側揮劍) | assets/characters/warrior_attack.png(需去背) |
| 7df66af7-0880-4ed3-9af4-a511d56eb549 | 戰士・受擊姿勢(後仰冒星) | assets/characters/warrior_hurt.png(需去背) |

tile / props:

| job_id | 素材 | 目標路徑 |
|---|---|---|
| 4208b9c0-6a38-4998-97e2-0a1b8a89ff55 | 草地無縫 tile | assets/tiles/grass.png |
| af367ece-1a95-4e55-84da-7e57fd6ea619 | 土徑無縫 tile | assets/tiles/dirt.png |
| 16c8e59b-a746-4822-b3ed-3b9f81c7afe6 | 松樹 prop | assets/props/tree.png(需去背) |
| 6917079a-6947-4101-8594-14ddfec97503 | 岩石群 prop | assets/props/rocks.png(需去背) |
| 497e18b8-b676-49c0-9570-3539534471b1 | 池塘 prop | assets/props/pond.png(需去背) |
| 93d89ba6-e74b-4ed6-9849-f90e7462a933 | 柵欄段 prop | assets/props/fence.png(需去背) |
| 108250f9-2abb-474a-abd5-eb2961006424 | 村門 prop | assets/props/gate.png(需去背) |

## 待生成(P3)
- 旅人立繪/俯視小人、戰士俯視小人(地圖用,上下左右 4 向)
- 刺客/法師立繪 + 背影、學徒剪影
- 開場分鏡背景、地圖俯視地形
- 按鈕/對話框/條框 UI、攻擊特效、霧效
- 音效:見 audio 段(本檔更新)
