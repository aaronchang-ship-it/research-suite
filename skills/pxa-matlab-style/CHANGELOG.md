# matlab-style skill — CHANGELOG

## v0.3（2026-12-05，plugin 1.22.0）

起因：本 skill 與維護者專案的 `CLAUDE.md` 各寫一份撰碼規則，且都寫「衝突時以本檔為準」。
維護者裁定：本 skill 為撰碼風格的正本，專案 `CLAUDE.md` 只留專案特有內容；有出入的規則
依專案 61 支現行 `.m` 的實際寫法定案。

| # | 變更 | 依據（有用到的檔案數） | 落點 |
|---|------|------|------|
| 1 | 開頭寫明本檔是正本，以及專案 `CLAUDE.md` 哪些內容優先 | 維護者裁定 | 開頭 |
| 2 | 角度換算改用 `rad2deg` / `deg2rad`，不用 `convang` | 11 支對 4 支 | §9、§14 |
| 3 | 既有檔案沿用原有引號，使用者點名才統一；新程式仍一律 `"` | 舊檔未被統一改；新檔全為 `"` | §8、§14 |
| 4 | 檔頭加入 `States`、模型的 `Inputs` / `Outputs`、case 清單（與 Simulink 模型相關時才列，放 `Workflow` 之後，標題加括號說明）；引文與 `Ref` 之間空一行 | trim、線性化、設計腳本的現行檔頭 | §2.1 |
| 5 | `Copyright` 年份 = `Modified` 的年份 | 專案定案 | §2.1 |
| 6 | 「一行一敘述」的例外統一為兩個：case table、檔頭清除指令（原 §1 與 §5.1 寫法不一致） | trim 腳本的 case table | §5.1 |
| 7 | 繪圖補上：一張圖不超過 3 列、頻譜類、dB 類 `YLim`、colormap 一律 `turbo` | 專案 `CLAUDE.md` 繪圖慣例；`turbo` 為維護者偏好 | §11 |
| 8 | 補上原本只寫在專案 `CLAUDE.md` 的規則：函式以 `end` 收尾、檔名 = 頂層函式名、類別 UpperCamelCase、避免負向名 | 專案 `CLAUDE.md` | §2.2、§13 |
| 9 | 版本控制改為選配：`Modified` 列不再提版本控制；統一流程的回報依專案有無版本控制二選一 | 維護者裁定 | §2.1、§14 |

維持不變、專案現行檔案已大多符合的規則：iterator `index<Meaning>`（43 支對 5 支）、
`tiledlayout` 不用 `subplot`（15 支對 5 支）、`groot` 預設、`%% Step N:` 分段。

撰寫時的解讀（維護者未逐項確認）：
- 角度以外的換算（`convangvel`、`convvel`、`convacc`、`convlength`）維持原規則，專案有 8 支在用。
- dB 類的 `yMargin`、`yStep` 與頻譜的 `XLim` / `YLim` 數值屬於專案，skill 只寫做法。

待辦：
- 個人版 v0.1（`~\.claude\skills\pxa-matlab-style`）仍在同一台機器上，會與本版同時被載入，待維護者移除。
- `pxa-matlab-project` 的 `templates/CLAUDE.md` 仍內嵌一份撰碼準則，待專案 `CLAUDE.md` 瘦身定案後同步。
- 待決事項 a、b、c 不變。

## v0.2（2026-11-21，plugin 1.15.0）

起因：v0.1 是個人 skill，只在一台機器上；本版依九支現行 `.m`（控制設計腳本與兩支共用函式、
電池回放與 preset 腳本、馬達與螺旋槳 preset 腳本、獨立模擬腳本）歸納後移入 research-suite。
專案名稱、型號、單位名稱等專屬內容未帶入，範例改為通用寫法。

| # | 變更 | 落點 |
|---|------|------|
| 1 | 檔頭範本寫進 skill（原本指向專案 `CLAUDE.md`）：腳本、函式檔、local function 三種 | §2 |
| 2 | 「Per MathWorks guidance」只在本次對話讀過文件頁時才引用 | §2.1 |
| 3 | 分段：`%% Initialization` → `%% Step N:`（對應 Workflow）→ `%% Local Functions` | §3 |
| 4 | 數值表與文字表的寫法；參數 struct（型號命名、扁平一層、`<?>` 標記、來源資料原樣保留） | §5.2、§5.3 |
| 5 | 具名常數的寫法（換算方向、單位、來源）；調整值一律具名 | §9 |
| 6 | 輸出：欄名帶單位字尾、`RowNames`、進度與存檔訊息、共用表格函式 | §10 |
| 7 | 繪圖：`DefaultLineLineWidth`、`tiledlayout` 間距、線型與顏色慣例、`exportgraphics` | §11 |
| 8 | 路徑兩種寫法；`Simulink.SimulationInput`；只關自己載入的模型；`save` 明列變數 | §12 |
| 9 | 匿名函數例外：求解器的目標函數 handle | §12 |
| 10 | 命名補充：`was` 開頭、`flag.<name>`、`<what>File` / `<what>Dir`、`fig<What>` / `ax<What>`、錯誤訊息 | §13 |
| 11 | 統一流程補充：被呼叫腳本以變數名讀 workspace 時不可改名；`subplot`、逐軸 `set(gca)` 列入風格修正 | §14 |

沿用 v0.1、未放寬的規則（現行檔案中仍有不符之處，統一時依 §14 處理）：
iterator 不用 `k`、等號成組對齊、不用 `subplot` 與逐軸 `set(gca, ...)`、本文不再出現清除指令、
角度換算用 `convang`、換算係數具名。

待辦：
- 待決事項 a（字體階層、標題與圖號）、b（case table 列說明位置）、c（黃金範例檔）。

## v0.1（2026-10-30）

個人 skill 草稿，經四輪問答建立：版面、等號對齊、case table、迴圈、switch、字串與 Name-Value、
Toolbox 單位換算、`disp(table)`、繪圖預設、命名、統一既有檔案的流程。
