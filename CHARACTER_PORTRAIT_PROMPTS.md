# 角色正面立繪生成 Prompt(刺客 / 法師 / 學徒)

> 對齊 `ART_STYLE.md` 與既有 `assets/characters/warrior_front.png`。
> 用途:選角畫面大立繪 + 戰鬥正面。生成後 **remove_background → PNG**,放進
> `assets/characters/`,檔名照「目標路徑」。
> **一致性訣竅**:若 Higgsfield 支援參考圖,把 `warrior_front.png` 當 style reference 一起丟,
> 並用同一組 seed,確保臉型/比例/筆觸和戰士一致。比例 **1:1 方形(1024×1024)**。

---

## 共用風格前綴(每隻都貼在最前面)

```
chibi capybara character, full body, front view, standing idle pose facing the viewer,
round chubby body, warm brown fur (#b08a5c), small round ears, gentle dot eyes,
rosy blush cheeks, thick clean dark outline, flat cel-shaded coloring with soft subtle gradients,
cute and cozy, European medieval fantasy village tone (Dragon Quest / Zelda style),
hand-drawn 2D game character illustration, centered, whole character visible with margin,
plain flat solid pastel background for easy cutout,
```

## 共用負面詞(Negative prompt)

```
photorealistic, 3D render, pixel art, realistic fur, harsh shadows, busy or detailed background,
multiple characters, text, logo, watermark, extra limbs, deformed hands, blurry, cropped, cut off
```

---

## 1. 刺客水豚(快速攻擊型) → `assets/characters/assassin_front.png`

```
<共用風格前綴>
a nimble assassin capybara, wearing a dark hooded cloth scarf / ninja headwrap around the head,
dark navy-blue outfit with light leather straps and belt, holding one small short dagger,
light agile ready stance, sly confident half-closed eyes,
cool blue-grey accent palette (#8ea7ff), sense of speed and stealth
```

## 2. 法師水豚(遠距魔法型) → `assets/characters/mage_front.png`

```
<共用風格前綴>
a wise mage capybara, wearing a tall pointed wizard hat and a simple flowing robe/cloak,
holding a wooden staff topped with a softly glowing magic crystal orb,
calm gentle wise expression, soft purple accent palette (#c79bff),
faint warm magical glow around the staff
```

## 3. 學徒水豚(學習成長型) → `assets/characters/student_front.png`

```
<共用風格前綴>
a young apprentice capybara, simple humble tunic with a small satchel of books,
holding a single glowing word-card / a quill, eager curious bright round eyes,
fresh green accent palette (#7ee08a), beginner and hopeful look
```

> 學徒在 Alpha 是訂閱保留角色,遊戲內顯示為**剪影 + ???**。
> 上面這張是「解鎖後」的正式立繪;鎖定態的剪影我在程式端直接把立繪壓暗生成,**不需另外出圖**。

---

## 進場與接線

1. 三張生成 → 去背 → 命名 `assassin_front.png` / `mage_front.png` / `student_front.png` → 放 `assets/characters/`。
2. 丟一份到 `assets/unsorted/` 我幫你歸檔也行。
3. 我把 `character_select.gd` 的 `PORTRAITS` 對應接上(目前只有 warrior),三隻就會在舞台顯示本尊而非染色佔位。

## (選配)之後的戰鬥背影版

ART_STYLE 列了刺客/法師的「戰鬥背影」(左下站位用,¾ 背側)。要做時沿用同前綴,把
`front view, facing the viewer` 改成 `back view, three-quarter from behind, facing away`,
檔名 `assassin_back.png` / `mage_back.png`。
