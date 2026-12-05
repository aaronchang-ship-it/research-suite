# matlab-project skill — CHANGELOG

## v1.5（2026-12-05，plugin 1.22.0）

起因：維護者要求專案 `README.html` 的設計流程要讓讀者看到每一步對應哪支程式、需要哪些素材、產出哪些結果，
並畫出多層迴圈的疊代；指定用 PlantUML 的時序圖表示。先在維護者的專案做出五張圖，確認效果後把做法收進 skill。

| # | 變更 | 落點 |
|---|------|------|
| 1 | 新增 §10.5「流程時序圖」：參與者、訊息、迴圈、依據、分圖、圖前後文字的規則，以及四步做法與限制 | SKILL.md §10.5、§10.1 |
| 2 | 新增 `scripts/make_sequence_svg.py`（只用 Python 標準函式庫，由 JSON 訊息清單產生 `.puml`、SVG、可貼入的 HTML 片段）與 `scripts/sequence_example.json`（通用範例，不含任何專案內容） | scripts/ |

撰寫時的解讀（維護者未逐項確認）：
- 時序圖是新增，不取代原本的概觀圖（維護者表示現有的圖很清楚，擔心改了效果不好）。
- 不用 PlantUML 本身出圖：維護者的電腦沒有 Java，且不把專案內容送到線上伺服器；所以由腳本照 PlantUML 的畫法產生 SVG，另附 `.puml` 原始碼。
- 一張圖寬度上限約 1200 px、圖號接在概觀圖之後，是照這次做出來的結果定的。

待辦：
- `.puml` 輸出尚未用真正的 PlantUML 驗證（角括號與反斜線的顯示）。
- 腳本的配色借用 `pxa-diagram` 的角色色，但畫布寬度不是該 skill 的固定值，兩邊尚未對齊。
- `templates/README.html` 第 5 節還沒有放時序圖的佔位。

## v1.4（2026-12-05，plugin 1.22.0）

起因：維護者說明 `data\` 的五個整合層級同時是驗證的先後順序，並就整合測試資料裁定五點。

| # | 變更 | 依據 | 落點 |
|---|------|------|------|
| 1 | SIL、HIL1、HIL2、飛測四個階段都依測試日期分資料夾 `<YYYYMMDD>\`（原為資料夾內平放） | 維護者裁定「都要」 | SKILL.md §4、§5.1、§5.3 |
| 2 | 刪除 ulog 檔名規則（原 §6.3）；ulog 保留交付時的原檔名 | ulog 來自 SIL、HIL、飛測不同的工程師，命名方式不一，維護者裁定先不管 | SKILL.md §5.3、§6.2、§9 |
| 3 | ulog 的分析產出（圖、表、報告素材）放 `output\<階段>\<YYYYMMDD>\<ulog 主檔名>\`，不放 `data\` | 維護者指定 `output\flight\`，方便寫報告、人工檢核、交給其他工程師 | SKILL.md §4、§5.3 |
| 4 | 整合階段的資料夾只收本專案機型的資料 | 維護者：其他機型的 ulog 是暫放，之後移到別的專案 | SKILL.md §5.3 |
| 5 | §5 開頭寫明整合層級同時是驗證的先後 | 維護者說明 | SKILL.md §5 |
| 6 | 三份範本與 `folder_tree.xlsx`（52 → 59 列）同步 | — | templates、folder_tree.xlsx |
| 7 | 共用 ulog 工具的資料夾由 `library\ulog\` 改名 `library\ulogpost\` | 維護者專案的實際名稱（函式前綴 `ulogpost_`），維護者裁定 | SKILL.md §2、§4、§5.3、§7、§10.1、templates、folder_tree.xlsx |
| 8 | `README.html` 撰寫規則新增「圖表優先」：大量、精美、詳細的圖表為最高原則，但仍要有文字說明 | 維護者裁定 | SKILL.md §10.2 |

撰寫時的解讀（維護者未逐項確認）：
- 維護者只說飛測的分析產出放 `output\flight\`；SIL、HIL 比照放 `output\sil\`、`output\hil1\`、`output\hil2\`。
- 分析產出底下再依「日期、ulog 主檔名」分兩層，是為了與 `data\` 的日期資料夾對應。
- 由 ulog 轉出、給下游腳本讀的 `.mat` 依產出雙軌留在 `workspace\`。
- 放錯位置的規格書、合約類文件：skill 不新增位置，歸檔時照 §9.2 回報。

## v1.3（2026-12-05，plugin 1.22.0）

起因：維護者裁定兩件事。（一）第 1 層資料夾分標配與選配，例如 `veristand\` 不是每個 MATLAB 專案都需要；
（二）`README.md` 與 `CLAUDE.md` 是給 Claude Code 讀的，給人看的要另外做 HTML，並指定兩份現行的 HTML 為好的範例
（一份專案說明書、一份設計流程頁）。

| # | 變更 | 落點 |
|---|------|------|
| 1 | 第 1 層資料夾分標配九個（data / workspace / library / model / design / harness / output / documents / temp）與選配三個（veristand / research / third）；選配有需求才開 | SKILL.md §2、§4、§7 |
| 2 | 新增選配 `research\`（文獻原檔與知識庫，內部依 `pxa-literature`）與 `third\`（第三方程式與工具） | SKILL.md §2、§4 |
| 3 | 根目錄文件的讀者：`CLAUDE.md`、`README.md` 給 Claude Code；`README.html` 給人；給人看的內容不只寫在 `.md` | SKILL.md §2、§10 |
| 4 | 新增主題說明頁：根目錄 `<project>_<主題>.html`，圖在前、對照表在後、最後寫現況與缺口 | SKILL.md §10.4 |
| 5 | HTML 的圖可用內嵌 SVG（畫法依 `pxa-diagram`），不再限定 HTML / CSS 方塊 | SKILL.md §10.2 |
| 6 | 三份範本標出選配列與讀者；`folder_tree.xlsx` 加「配置」欄（標配／選配／工具產生／根目錄檔案）、`research\` 與 `third\` 兩列，共 52 列；標配九個排在選配三個之前 | `templates/`、`folder_tree.xlsx` |

依據：維護者三個專案的第 1 層資料夾。前八個標配三個專案都有；`veristand\`、`temp\` 各有兩個專案有；
`research\` 一個專案有（底下是 `obsidian` / `source` / `temp`）；第三方資料夾兩個專案有，名稱分別是 `third\` 與 `ThirdParty\`。

維護者定案（2026-12-05）：`temp\` 列為標配（收件匣歸檔是每個專案都要有的流程，人工歸檔容易失誤）；`research\`、`third\` 列為選配；第三方資料夾的名稱取 `third\`。

撰寫時的解讀（維護者未逐項確認）：
- 主題說明頁的規則由一份範例歸納；`folder_tree.xlsx` 多了「配置」欄，超出原先指定的五欄。

待辦：
- `pxa-literature` 仍假設 `source` / `obsidian` 在專案根目錄，尚未改為 `research\` 底下。

## v1.2.1（2026-12-05，plugin 1.22.0）

起因：範本與搬移流程都假設專案以 git 管理，但維護者的專案資料夾目前沒有版本庫。
維護者裁定：版本控制是選配，不見得每個專案資料夾都有，依狀況選做法。

| # | 變更 | 落點 |
|---|------|------|
| 1 | 新增「版本控制是選配」：有與沒有版本控制時，基線、回報、還原、產出歷程各怎麼做；原 §2.1 相依鏈順延為 §2.2 | SKILL.md §2.1 |
| 2 | 搬移的基線與驗證、`.gitkeep`、Project 暫存區的坑改為依 §2.1 | SKILL.md §6.1、§7、§8.2 |
| 3 | 三份範本的 git 相關列改成二選一的佔位字；`Modified` 列不再提 git | `templates/` |
| 4 | 新增資料夾樹總表：欄位 L1 / L2 / L3 / L4 / 用途，階梯式排列，50 列；另有「說明」工作表 | `folder_tree.xlsx` |

撰寫時的解讀（維護者未逐項確認）：
- 沒有版本控制時，搬移的回報附雜湊比對結果；需要保留舊版產出時在檔名加日期。
- Claude 不替專案建立或移除版本庫。
- `folder_tree.xlsx` 只有四個層級欄，`source\` 底下選用的測試層（第 5 層）與 `source\` 寫在同一格 `source\<測試>\`。

待辦：
- `folder_tree.xlsx` 以 xlsxwriter 產生，讀回驗證過結構，尚未在 Excel 實際開啟檢視版面。

## v1.2（2026-11-22，plugin 1.17.0）

起因：`data\` 原本把「分系統資料」與「整合測試階段」兩類並列；改成單一軸線——第 2 層是整合層級。
同時新增 `temp\` 收件匣。九個第 1 層資料夾與相依鏈不變。

| # | 變更 | 落點 |
|---|------|------|
| 1 | `data\` 第 2 層改為整合層級：module → system → simulation → ground → flight；三個判斷問句 | SKILL.md §5.1 |
| 2 | `module`、`system` 的 L3 根目錄可放該 L3 專屬的腳本與模型檔（`.slx`），不上 project path | SKILL.md §3、§5.2 |
| 3 | `simulation` / `ground` / `flight` 只收四個階段的 ulog，資料夾內平放；機上地面測試不在收件範圍 | SKILL.md §5.3 |
| 4 | ulog 檔名規則：`<階段>_<機型版本>_NO<架次>_<YYYYMMDD>_<HHMM>` | SKILL.md §6.3 |
| 5 | 跨階段共用的 ulog 工具集中到 `library\ulog\`；原「放 `data\` 根目錄」作廢；`library\` 定義放寬為也收共用 `.m` 工具 | SKILL.md §2、§4、§5.3 |
| 6 | 新增 `temp\` 收件匣與工作 E（主動檢查、歸檔清單、確認後搬移）；原 §9、§10 順延為 §10、§11 | SKILL.md §1、§2、§9 |
| 7 | 三份範本的 `data\`、`library\`、`temp\`、ulog 檔名段落同步 | `templates/` |

由維護者裁定：公開 repo 的範例用虛構代號與佔位字；L3 根目錄的 `.slx` 不上 project path。

撰寫時的解讀（維護者未否決）：
- `simulation\sil`、`ground\hil1`、`ground\hil2`、`flight` 內全部平放，不開 `source` / `mat` / `figure`。
- 只給單一階段用的分析腳本放該階段資料夾；兩個階段以上共用才進 `library\ulog\`。
- 專案 `CLAUDE.md` 對 `temp\` 另有定義時，不啟動工作 E。

待辦：
- `templates/CLAUDE.md` 已與維護者的原始專案範本不同，原始範本待同步。
- HIL2 的非 ulog 資料（例如激振器或加速規紀錄）放哪裡尚未規定。
- `library\ulog\` 內現有多個版本，整合另案處理。
- `README.html` 範本本次改動處，以無頭瀏覽器在深色模式、寬 1200 px 看過圖 A 的模組庫層與資料層、
  第 8 節資料夾表（版面正常）；圖 B、第 8 節 `data\` 編排表、第 10 節、淺色模式與列印尚未實際檢視。

## v1.1（2026-11-21，plugin 1.16.0）

起因：專案 README 改為 MD 與 HTML 雙軌並行——`README.md` 是文字精簡版，`README.html` 是完整的專案說明書。

| # | 變更 | 落點 |
|---|------|------|
| 1 | 新增工作 D「寫或更新 README」：兩份的定位、HTML 章節、撰寫規則、同步規則 | SKILL.md §1、§9 |
| 2 | 新增 `README.html` 範本：沿用維護者實際專案說明書的版面與三張圖（分層架構、資料交換、工作流程），內容換成佔位字 | `templates/README.html` |
| 3 | `README.md` 範本加一行指向 `README.html`，根目錄檔案列補上 `README.html` | `templates/README.md` |
| 4 | 建立新專案時一併複製 `README.html` | SKILL.md §2、§7 |

待辦：
- `README.html` 範本以無頭瀏覽器在深色模式、寬 1200 px 看過第 0–3 節與圖 A（版面正常）；
  圖 B、圖 C、第 5 節以後、淺色模式與列印只檢查了標籤成對與目錄節次一致，尚未實際檢視。

## v1.0（2026-11-21，plugin 1.15.0）

由維護者的 MATLAB / Simulink 專案範本（根目錄 `CLAUDE.md` 與 `README.md`）整理成 skill。
範本兩檔原樣收在 `templates/`，新專案複製後取代佔位字即可使用。

| 內容 | 落點 |
|---|---|
| 三種工作：建立新專案、歸類檔案、盤點既有專案 | SKILL.md §1 |
| 九個第 1 層資料夾、相依鏈與三條規則 | SKILL.md §2 |
| 模型放哪裡的三個問句 | SKILL.md §3 |
| 檔案歸類表；規則沒涵蓋時不自創資料夾 | SKILL.md §4 |
| `data\` 編排：分系統資料、整合測試階段 | SKILL.md §5 |
| 產出雙軌與命名 | SKILL.md §6 |
| 建立新專案的步驟 | SKILL.md §7 |
| 盤點表、搬移規則、已知的坑 | SKILL.md §8 |

範本以外、由實作經驗補上的內容：§8 的引用搜尋、搬移步驟與四個已知的坑；
§7 哪些資料夾上 project path。

待辦：
- 範本 `CLAUDE.md` §3、§4（撰碼準則與檔頭）與 `pxa-matlab-style` 內容重疊，
  且「既有檔案的引號是否統一改」兩處寫法不同，待維護者裁定以哪一份為準。
- 論文、規格書、第三方程式、停用檔案的位置範本未定。
