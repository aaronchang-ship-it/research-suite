# cis skill — CHANGELOG

## v0.2.2（2026-12-03，plugin 1.21.2）

由維護者裁定：簡報封面在底圖上加遮色，標誌要在遮色之上。新增透明底的反白橫式標誌 `cis/logo_white_clear.png`
（由 `logo_white.png` 去掉炭灰底），`brand.json` 加 `logo.white_clear`；§7 的反白版底色規則放寬為
「炭灰底，或炭灰底加遮色的簡報封面（用透明底版）」，仍不放在藍底。

## v0.2.1（2026-12-03，plugin 1.21.1）

由維護者裁定：內頁標題改用品牌藍。`color.secondary` 的用途加入「內頁標題」，`color.primary` 的用途拿掉「標題」（SKILL.md §4）。

## v0.2（2026-12-03，plugin 1.21.0）

起因：取得品翔航太（PATUNG AERO）的標誌檔與 Logo 設計說明，且 repo 將改為私人。
品牌資料改放在本 skill 內，配色與標誌規則依設計說明重寫。

| 內容 | 落點 |
|---|---|
| 品牌資料夾 `cis/`：`brand.json`、設計說明 PDF、橫式標誌（全彩、反白）、圖形標誌、字樣 | `cis/` |
| 取值順序改為 `defaults/brand.json` → `cis/brand.json`；不再讀取 `%USERPROFILE%\.pxa\brand\` | SKILL.md §1、§2 |
| 配色改為藍黑：`primary` 炭灰 35363A、`secondary` 品牌藍 295CAA；新增 `logo_black` | SKILL.md §4、`cis/brand.json` |
| 標誌組合表與規則：反白版只放炭灰底、留白 0.25 倍 | SKILL.md §7 |
| 新增「品牌意象」一節：四個元素的意義與取材方式 | SKILL.md §8 |

由維護者裁定：
- 標誌與設計說明放進 repo，repo 之後改為私人。
- 設計說明英文段落末尾的「PINXIANG AERO」是誤植，英文名稱為 PATUNG AERO。

撰寫時的解讀（維護者未否決）：
- 設計說明沒有列色碼：炭灰與品牌藍由第 1 頁的標誌組合圖取色，標誌黑由圖形標誌檔取色。
- 設計說明沒有規定留白、最小尺寸與字型：留白自訂為圖形高度的 0.25 倍，字型沿用 Noto Sans TC。
- 橫式標誌檔由設計說明內嵌的組合圖裁切（約 1000 px 寬），不是設計原檔。
- 強調色橘 F2A541 不在設計說明內，沿用 v0.1 的版面自訂值。

待辦：
- 取得標誌的向量原檔（設計說明末頁有雲端資料夾連結），換掉裁切的點陣圖，並補上 PATUNGKUON 與中文全名兩種組合。
- `defaults/brand.json` 的通用預設值仍是 v0.1 的藍色系，尚未決定是否保留。
- `pxa-presentation` 的 `scripts/build_template.ps1` 內的色碼與字型仍是寫死的，尚未改為讀 `brand.json`。
- `pxa-scribe`（docx）、`pxa-matlab-project`（README.html）尚未引用本 skill。

## v0.1（2026-11-23，plugin 1.18.0）

建立。起因：簡報的配色與字型原本寫在 `pxa-presentation`，圖也要用到顏色；
為避免兩份，集中成一個 skill。

| 內容 | 落點 |
|---|---|
| 值分兩處（公開的中性預設值、私有品牌包）與取值順序 | SKILL.md §1 |
| 品牌包的內容與 `brand.json` 欄位 | SKILL.md §2、§3 |
| 品牌色與版面色七個角色 | SKILL.md §4 |
| 圖用的角色色與分層橫帶色 | SKILL.md §5 |
| 字型、標誌規則 | SKILL.md §6、§7 |
| 中性預設值 | `defaults/brand.json` |

由維護者裁定：
- 配色不放 `pxa-standards`，另立 `pxa-cis`。
- 三個 skill 的分工：`pxa-cis` 管顏色、字型、標誌的值；`pxa-diagram` 管圖的畫法；
  `pxa-presentation` 管簡報種類、版面與流程。
- 含標誌與單位名稱的內容放私有品牌包，公開 repo 只放中性預設值（承 `pxa-presentation` 的裁定）。

撰寫時的解讀（維護者未否決）：
- 圖用的角色色代表角色、不代表品牌，放在公開的預設值。
- 品牌包的 `brand.json` 只寫要覆蓋的欄位，其餘沿用預設值。
- 標誌的留白與可用底色因識別規範而異，數值寫在品牌包，不寫在公開的 SKILL.md。

待辦：
- 角色色的底色由圖片取色，框線色是目視估計；待取得原始檔後核對。
- `pxa-presentation` 的 `scripts/build_template.ps1` 內的色碼與字型仍是寫死的，尚未改為讀 `brand.json`。
- `pxa-scribe` 的 docx 範本、`pxa-matlab-project` 的 `README.html` 範本尚未改為引用本 skill。
- 品牌包內的標誌是點陣圖，待換成向量檔。
