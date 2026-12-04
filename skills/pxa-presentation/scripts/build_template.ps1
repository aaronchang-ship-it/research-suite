<#
.SYNOPSIS
    重建 pxa-presentation 的簡報範本（.potx）與示範簡報（.pptx）。
.DESCRIPTION
    以 PowerPoint 建立母片、佈景主題（配色、字型）與十三種版面，另存為範本；
    再用各版面做一份示範簡報（含原生圖表與流程圖）。需要本機安裝 PowerPoint 與 Excel（圖表資料）；檔案須以 UTF-8（含 BOM）儲存。
    不給 -LogoColor 與 -LogoWhite 時產出不含標誌的範本。
    -CoverArt 是封面與章節頁共用的底圖（scripts/build_topo.py 產生的玉山等高線圖層）；不給則留素色底。
    -ChapterArt 只在章節頁要用另一張底圖時才給。
    -BodyArt 是內頁（白底頁）的底圖，鋪在母片最底層；不給則內頁為純白。
.EXAMPLE
    .\build_template.ps1 -OutDir C:\work\out
    .\build_template.ps1 -OutDir C:\work\out -LogoColor ..\..\pxa-cis\cis\logo_color.png -LogoWhite ..\..\pxa-cis\cis\logo_white_clear.png -CoverArt ..\assets\topo_cover.png -BodyArt ..\assets\body_mountain.png
#>
param(
    [Parameter(Mandatory)][string]$OutDir,   # 產出資料夾（絕對路徑）
    [string]$LogoColor,                       # 全彩標誌，放白底頁右上
    [string]$LogoWhite,                       # 反白標誌（透明底），放封面與章節頁
    [string]$CoverArt,                        # 封面底圖（透明底 PNG，16:9）
    [string]$ChapterArt,                      # 章節頁底圖；不給則沿用 -CoverArt
    [string]$BodyArt,                         # 內頁底圖（已淡化的不透明圖，16:9）
    [string]$Plot                             # 示範簡報用的圖檔；不給則圖的佔位框留空
)
$ErrorActionPreference = 'Stop'
$Neutral = -not ($LogoColor -and $LogoWhite)
foreach ($n in 'LogoColor','LogoWhite','CoverArt','ChapterArt','BodyArt','Plot') {
    $v = Get-Variable $n -ValueOnly; if ($v) { Set-Variable $n (Resolve-Path $v).Path }   # PowerPoint 需要絕對路徑
}
New-Item -ItemType Directory -Force $OutDir | Out-Null

function Set-ThemeHantFont([string]$Path) {
    # 繁中版 PowerPoint 的佈景主題另有 Hant 專用字型，會蓋過東亞字型設定；這裡一併改掉
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zip = [IO.Compression.ZipFile]::Open($Path, 'Update')
    try {
        foreach ($e in @($zip.Entries | Where-Object { $_.FullName -match '^ppt/theme/theme\d+\.xml$' })) {
            $rd = New-Object IO.StreamReader($e.Open(), [Text.Encoding]::UTF8); $x = $rd.ReadToEnd(); $rd.Close()
            $x = $x -replace 'script="Hant" typeface="[^"]*"', 'script="Hant" typeface="Noto Sans TC"'
            $st = $e.Open(); $st.SetLength(0)
            $wr = New-Object IO.StreamWriter($st, (New-Object Text.UTF8Encoding $false)); $wr.Write($x); $wr.Close()
        }
    } finally { $zip.Dispose() }
}

function C([string]$hex) {
    $r = [Convert]::ToInt32($hex.Substring(0,2),16); $g = [Convert]::ToInt32($hex.Substring(2,2),16); $b = [Convert]::ToInt32($hex.Substring(4,2),16)
    return $r + 256*$g + 65536*$b
}
# msoThemeColorIndex
$T1 = 13; $BG1 = 14; $T2 = 15; $BG2 = 16; $A1 = 5; $A2 = 6; $A3 = 7; $A4 = 8; $A5 = 9

$ppt  = New-Object -ComObject PowerPoint.Application
$pres = $ppt.Presentations.Add(0)
$pres.PageSetup.SlideWidth = 960; $pres.PageSetup.SlideHeight = 540
$m = $pres.SlideMaster
$m.Name = 'PXA Presentation'

# ---- theme ----
$cs = $m.Theme.ThemeColorScheme
# 依 pxa-cis：dk2＝color.primary（炭灰），accent1＝color.secondary（品牌藍）
$cols = @('1B2733','FFFFFF','35363A','EEF1F5','295CAA','5B7FBF','F2A541','5F6B76','C9D3DA','231F20','295CAA','5F6B76')
for ($i = 1; $i -le 12; $i++) { $cs.Colors($i).RGB = (C $cols[$i-1]) }
$fs = $m.Theme.ThemeFontScheme
foreach ($k in 1,3) { $fs.MajorFont.Item($k).Name = 'Noto Sans TC'; $fs.MinorFont.Item($k).Name = 'Noto Sans TC' }

# ---- master placeholders ----
foreach ($s in @($m.Shapes)) {
    switch ($s.PlaceholderFormat.Type) {
        1  { $s.Left = 40; $s.Top = 20; $s.Width = $(if ($Neutral) { 880 } else { 715 }); $s.Height = 60
             $s.TextFrame.VerticalAnchor = 3; $s.TextFrame.WordWrap = -1
             $s.TextFrame.MarginLeft = 0; $s.TextFrame.MarginRight = 0; $s.TextFrame.MarginTop = 0; $s.TextFrame.MarginBottom = 0
             $f = $s.TextFrame.TextRange.Font; $f.Size = 32; $f.Bold = -1; $f.Color.ObjectThemeColor = $A1   # 內頁標題用品牌藍
             $s.TextFrame.TextRange.ParagraphFormat.Alignment = 1
             $s.TextFrame2.AutoSize = 2
             $s.TextFrame.TextRange.Text = '按一下以編輯標題：主題＋結論句' }
        2  { $s.Left = 40; $s.Top = 96; $s.Width = 880; $s.Height = 370
             $s.TextFrame.MarginLeft = 0; $s.TextFrame.MarginRight = 0; $s.TextFrame.MarginTop = 0; $s.TextFrame.MarginBottom = 0
             $sz = 18,16,14,14,14
             for ($i = 1; $i -le 5; $i++) {
                 $p = $s.TextFrame.TextRange.Paragraphs($i)
                 $p.Font.Size = $sz[$i-1]; $p.Font.Color.ObjectThemeColor = $T1
                 $p.ParagraphFormat.SpaceBefore = 6; $p.ParagraphFormat.SpaceWithin = 1.1
                 $p.ParagraphFormat.Bullet.Font.Color.ObjectThemeColor = $A1
                 $q = $s.TextFrame2.TextRange.Paragraphs($i).ParagraphFormat; $q.LeftIndent = 18*$i; $q.FirstLineIndent = -18
             } }
        16 { $s.Delete() }
        15 { $s.Left = 40; $s.Top = 510; $s.Width = 500; $s.Height = 16
             $s.TextFrame.MarginLeft = 0; $s.TextFrame.TextRange.ParagraphFormat.Alignment = 1
             $s.TextFrame.TextRange.Font.Size = 10; $s.TextFrame.TextRange.Font.Color.ObjectThemeColor = $A4 }
        13 { $s.Left = 860; $s.Top = 510; $s.Width = 60; $s.Height = 16
             $s.TextFrame.MarginRight = 0; $s.TextFrame.TextRange.ParagraphFormat.Alignment = 3
             $s.TextFrame.TextRange.Font.Size = 10; $s.TextFrame.TextRange.Font.Color.ObjectThemeColor = $A4 }
    }
}
if (-not $Neutral) { $lg = $m.Shapes.AddPicture($logoColor, 0, -1, 770, 26, 150, 32); $lg.Name = 'Logo' }
# 標題下方的細線與藍色短線
$ln = $m.Shapes.AddLine(40, 86, 920, 86); $ln.Name = 'TitleRule'; $ln.Line.ForeColor.ObjectThemeColor = 9; $ln.Line.Weight = 0.75
$ac = $m.Shapes.AddShape(1, 40, 84.5, 64, 3); $ac.Name = 'TitleAccent'; $ac.Line.Visible = 0; $ac.Fill.Solid(); $ac.Fill.ForeColor.ObjectThemeColor = 5

# ---- helpers ----
function Flat($s) { $s.TextFrame.MarginLeft = 0; $s.TextFrame.MarginRight = 0; $s.TextFrame.MarginTop = 0; $s.TextFrame.MarginBottom = 0 }
function Ind($s, [int]$i, [single]$left, [single]$first, [int]$bullet) {
    $q = $s.TextFrame2.TextRange.Paragraphs($i).ParagraphFormat
    $q.Bullet.Visible = $bullet; $q.LeftIndent = $left; $q.FirstLineIndent = $first
}
function NoBullet($s, [int]$n) { for ($i = 1; $i -le $n; $i++) { Ind $s $i 0 0 0 } }
function Ph($lay, [int]$type, $l, $t, $w, $h, [string]$prompt, [string]$name) {
    $s = $lay.Shapes.AddPlaceholder($type, $l, $t, $w, $h); $s.Name = $name
    try { $s.LockAspectRatio = 0 } catch { }
    $s.Left = $l; $s.Top = $t; $s.Width = $w; $s.Height = $h
    if ($prompt) { $s.TextFrame.TextRange.Text = $prompt }
    return $s
}
function TextPh($lay, $l, $t, $w, $h, [string]$prompt, [string]$name, [single]$size, [int]$bold, [int]$theme) {
    $s = Ph $lay 2 $l $t $w $h $prompt $name
    Flat $s; NoBullet $s 1
    $f = $s.TextFrame.TextRange.Font; $f.Size = $size; $f.Bold = $bold; $f.Color.ObjectThemeColor = $theme
    $s.TextFrame.TextRange.ParagraphFormat.SpaceBefore = 0
    return $s
}
function Source($lay) {
    $s = TextPh $lay 40 478 880 20 '來源：〔報告圖表編號，或 output\ 的檔名〕' 'Source' 10 0 $A4
    $s.TextFrame.VerticalAnchor = 3
}
function Card($s, [int]$theme) {
    try { $s.AutoShapeType = 1 } catch { }
    $s.Fill.Visible = -1; $s.Fill.Solid(); $s.Fill.ForeColor.ObjectThemeColor = $theme; $s.Line.Visible = 0
    $s.TextFrame.MarginLeft = 16; $s.TextFrame.MarginRight = 16; $s.TextFrame.MarginTop = 12; $s.TextFrame.MarginBottom = 12
}
function Bar($h, $l, $t, $w, $ht, [int]$theme) {
    # 強調條：卡片左側或上緣的細色條
    $a = $h.Shapes.AddShape(1, $l, $t, $w, $ht); $a.Name = 'Accent'; $a.Line.Visible = 0
    $a.Fill.Solid(); $a.Fill.ForeColor.ObjectThemeColor = $theme
    return $a
}
function FigPh($lay, $l, $t, $w, $h) {
    $s = Ph $lay 18 $l $t $w $h '按一下圖示插入圖片或圖表' 'Figure'
    $s.Fill.Visible = -1; $s.Fill.Solid(); $s.Fill.ForeColor.ObjectThemeColor = $BG2
    $s.Line.Visible = -1; $s.Line.ForeColor.ObjectThemeColor = $A5; $s.Line.Weight = 0.75
    return $s
}
function Section($lay, $l, $t, $w, $h, [string]$name) {
    # 分段文字：左側色條＋小標題＋內容
    $null = Bar $lay $l $t 3 $h $A1
    $s = Ph $lay 2 ($l + 14) $t ($w - 14) $h "小標題`r內容（按 Tab 降一階）" $name
    Flat $s; $s.TextFrame.TextRange.Paragraphs(2).IndentLevel = 2; NoBullet $s 2
    $p = $s.TextFrame.TextRange.Paragraphs(1); $p.Font.Size = 16; $p.Font.Bold = -1; $p.Font.Color.ObjectThemeColor = $A1; $p.ParagraphFormat.SpaceBefore = 0
    $p = $s.TextFrame.TextRange.Paragraphs(2); $p.Font.Size = 14; $p.Font.Bold = 0; $p.Font.Color.ObjectThemeColor = $T1; $p.ParagraphFormat.SpaceBefore = 6
    return $s
}
function Stat($lay, $l, $t, $w, $h, [string]$name) {
    $s = Ph $lay 2 ($l + 4) $t ($w - 4) $h "數值與單位`r說明（按 Tab 降一階）`r備註（再按一次 Tab）" $name
    Card $s $BG2; $s.TextFrame.VerticalAnchor = 3
    $null = Bar $lay $l $t 4 $h $A1   # 色條在卡片左側外緣；投影片上的佔位框會蓋住版面的圖形，不能重疊
    $tr = $s.TextFrame.TextRange
    $tr.Paragraphs(2).IndentLevel = 2; $tr.Paragraphs(3).IndentLevel = 3; NoBullet $s 3
    $p = $tr.Paragraphs(1); $p.Font.Size = 30; $p.Font.Bold = -1; $p.Font.Color.ObjectThemeColor = $A1; $p.ParagraphFormat.SpaceBefore = 0
    $p = $tr.Paragraphs(2); $p.Font.Size = 14; $p.Font.Bold = -1; $p.Font.Color.ObjectThemeColor = $T1; $p.ParagraphFormat.SpaceBefore = 2
    $p = $tr.Paragraphs(3); $p.Font.Size = 12; $p.Font.Bold = 0;  $p.Font.Color.ObjectThemeColor = $A4; $p.ParagraphFormat.SpaceBefore = 2
    return $s
}
function NewLayout([string]$name, [bool]$dark) {
    $lay = $m.CustomLayouts.Add($m.CustomLayouts.Count + 1); $lay.Name = $name
    if ($dark) {
        $lay.FollowMasterBackground = 0; $lay.Background.Fill.Solid(); $lay.Background.Fill.ForeColor.ObjectThemeColor = $T2
        $lay.DisplayMasterShapes = 0
        foreach ($s in @($lay.Shapes)) { if ($s.Type -eq 14 -and $s.PlaceholderFormat.Type -ne 1) { $s.Delete() } }
    } else {
        foreach ($s in @($lay.Shapes)) { if ($s.Type -eq 14 -and $s.PlaceholderFormat.Type -eq 16) { $s.Delete() } }
    }
    return $lay
}
function Art($lay, [string]$path) {
    # 整頁底圖放到最底層，上面蓋一層遮色（accent4 較淺 40%，透明度 45%）把等高線與山體壓淡；標誌與文字在遮色之上
    if ($path) {
        $v = $lay.Shapes.AddShape(1, 0, 0, 960, 540); $v.Name = 'Veil'; $v.Line.Visible = 0
        $v.Fill.ForeColor.ObjectThemeColor = 8; $v.Fill.ForeColor.Brightness = 0.4; $v.Fill.Transparency = 0.45; $v.ZOrder(1)
        $a = $lay.Shapes.AddPicture($path, 0, -1, 0, 0, 960, 540); $a.Name = 'Art'; $a.ZOrder(1)
    }
}
function TitleOf($lay) { foreach ($s in $lay.Shapes) { if ($s.Type -eq 14 -and $s.PlaceholderFormat.Type -eq 1) { return $s } } }

# 內頁底圖：放在母片最底層；封面與章節頁不顯示母片圖形，不受影響
if ($BodyArt) { $ba = $m.Shapes.AddPicture($BodyArt, 0, -1, 0, 0, 960, 540); $ba.Name = 'BodyArt'; $ba.ZOrder(1) }

$old = @($m.CustomLayouts)

# 1 封面
$lay = NewLayout '封面' $true
Art $lay $CoverArt
if ($CoverArt) {
    # 主峰標記；位置對應 build_topo.py 的 PEAK_XY
    $pk = $lay.Shapes.AddShape(7, 763, 262, 10, 9); $pk.Line.Visible = 0; $pk.Fill.ForeColor.ObjectThemeColor = $BG1; $pk.Name = 'Peak'
    $pl = $lay.Shapes.AddTextbox(1, 778, 258, 170, 14); $pl.Name = 'PeakLabel'; Flat $pl
    $pl.TextFrame.TextRange.Text = 'PATUNGKUON　3,952 m'; $pl.TextFrame.TextRange.Font.Size = 9; $pl.TextFrame.TextRange.Font.Color.ObjectThemeColor = $BG1
}
if (-not $Neutral) { $null = $lay.Shapes.AddPicture($logoWhite, 0, -1, 60, 56, 250, 53) }
$t = TitleOf $lay; $t.Left = 60; $t.Top = 170; $t.Width = 840; $t.Height = 100; $t.TextFrame.VerticalAnchor = 4
$t.TextFrame.TextRange.Font.Size = 48; $t.TextFrame.TextRange.Font.Color.ObjectThemeColor = $BG1; $t.TextFrame.TextRange.Text = '簡報標題'
$null = TextPh $lay 60 282 840 40 '副標題：簡報種類｜階段' 'Subtitle' 24 0 $BG1
$null = TextPh $lay 60 384 500 56 "單位`r報告人" 'Presenter' 16 -1 $BG1
$null = TextPh $lay 60 474 600 22 '報告編號 〔文件編號〕　〔版次〕　〔日期〕' 'DocId' 12 0 $BG1

# 2 章節頁
$lay = NewLayout '章節頁' $true
$null = TextPh $lay 60 130 400 96 '00' 'ChapterNo' 80 -1 $BG1
$t = TitleOf $lay; $t.Left = 60; $t.Top = 236; $t.Width = 840; $t.Height = 64; $t.TextFrame.VerticalAnchor = 3
$t.TextFrame.TextRange.Font.Size = 40; $t.TextFrame.TextRange.Font.Color.ObjectThemeColor = $BG1; $t.TextFrame.TextRange.Text = '章節標題'
$null = TextPh $lay 60 312 440 90 '本章要回答的問題，一至兩句' 'ChapterLead' 18 0 $BG1
Art $lay $(if ($ChapterArt) { $ChapterArt } else { $CoverArt })
if (-not $Neutral) { $null = $lay.Shapes.AddPicture($logoWhite, 0, -1, 60, 474, 150, 32) }

# 3 標題及內文
$lay = NewLayout '標題及內文' $false
$s = Ph $lay 2 40 96 880 370 $null 'Body'; Source $lay

# 4 圖與說明
$lay = NewLayout '圖與說明' $false
$null = FigPh $lay 40 96 532 370
$s = Ph $lay 2 592 96 328 370 $null 'Body'; $s.TextFrame.TextRange.Paragraphs(1).Font.Size = 16
Source $lay

# 5 圖與數字卡
$lay = NewLayout '圖與數字卡' $false
$null = FigPh $lay 40 96 532 370
$null = Stat $lay 592 96 328 110 'Stat1'; $null = Stat $lay 592 226 328 110 'Stat2'
$s = TextPh $lay 592 356 328 110 '對圖與數字的說明，兩至三句' 'Note' 14 0 $T1
$s.TextFrame.TextRange.ParagraphFormat.SpaceWithin = 1.15
Source $lay

# 6 表格
$lay = NewLayout '表格' $false
$null = Ph $lay 12 40 96 880 310 '按一下圖示插入表格' 'Table'
$null = TextPh $lay 40 418 880 48 '表格的判讀重點或備註' 'Note' 14 0 $T1
Source $lay

# 7 兩欄對照
$lay = NewLayout '兩欄對照' $false
foreach ($x in 40, 490) {
    $s = Ph $lay 2 $x 100 430 366 "欄標題`r內容（按 Tab 降一階）" ("Column" + $x)
    Card $s $BG2; $null = Bar $lay $x 96 430 4 $A1; $s.TextFrame.MarginTop = 14
    $s.TextFrame.TextRange.Paragraphs(2).IndentLevel = 2
    Ind $s 1 0 0 0; Ind $s 2 18 -18 -1
    $p = $s.TextFrame.TextRange.Paragraphs(1); $p.Font.Size = 20; $p.Font.Bold = -1; $p.Font.Color.ObjectThemeColor = $T2
    $p = $s.TextFrame.TextRange.Paragraphs(2); $p.Font.Size = 16; $p.Font.Bold = 0; $p.Font.Color.ObjectThemeColor = $T1
}
Source $lay

# 8 結論頁
$lay = NewLayout '結論頁' $false
$null = Stat $lay 40 96 280 134 'Stat1'; $null = Stat $lay 340 96 280 134 'Stat2'; $null = Stat $lay 640 96 280 134 'Stat3'
$s = Ph $lay 2 40 250 880 216 "論述主線`r結論一（按 Tab 降一階）" 'Thesis'
Card $s $T2; $s.TextFrame.MarginLeft = 24; $s.TextFrame.MarginTop = 20; $s.TextFrame.VerticalAnchor = 1
$s.TextFrame.TextRange.Paragraphs(2).IndentLevel = 2
Ind $s 1 0 0 0; Ind $s 2 26 -26 -1
$p = $s.TextFrame.TextRange.Paragraphs(1); $p.Font.Size = 14; $p.Font.Bold = -1; $p.Font.Color.ObjectThemeColor = $A3
$p = $s.TextFrame.TextRange.Paragraphs(2); $p.Font.Size = 18; $p.Font.Bold = 0; $p.Font.Color.ObjectThemeColor = $BG1
$p.ParagraphFormat.Bullet.Type = 2; $p.ParagraphFormat.SpaceBefore = 8; $p.ParagraphFormat.Bullet.Font.Color.ObjectThemeColor = $BG1
Source $lay

# 9 編號卡與結語
$lay = NewLayout '編號卡與結語' $false
foreach ($x in 40, 490) {
    $s = Ph $lay 2 $x 100 430 290 "01`r標題（按 Tab 降一階）`r說明（再按一次 Tab）" ("Card" + $x)
    Card $s $BG2; $null = Bar $lay $x 96 430 4 $A1; $s.TextFrame.MarginTop = 14; $s.TextFrame.VerticalAnchor = 1
    $tr = $s.TextFrame.TextRange; $tr.Paragraphs(2).IndentLevel = 2; $tr.Paragraphs(3).IndentLevel = 3; NoBullet $s 3
    $p = $tr.Paragraphs(1); $p.Font.Size = 30; $p.Font.Bold = -1; $p.Font.Color.ObjectThemeColor = $A1; $p.ParagraphFormat.SpaceBefore = 0
    $p = $tr.Paragraphs(2); $p.Font.Size = 18; $p.Font.Bold = -1; $p.Font.Color.ObjectThemeColor = $T1; $p.ParagraphFormat.SpaceBefore = 6
    $p = $tr.Paragraphs(3); $p.Font.Size = 14; $p.Font.Bold = 0;  $p.Font.Color.ObjectThemeColor = $A4; $p.ParagraphFormat.SpaceBefore = 10
}
$s = TextPh $lay 40 410 880 56 '這一頁的結語，一句話' 'Statement' 16 -1 $BG1
Card $s $T2; $s.TextFrame.VerticalAnchor = 3; $s.TextFrame.MarginTop = 0; $s.TextFrame.MarginBottom = 0
Source $lay

# 10 圖與分段文字
$lay = NewLayout '圖與分段文字' $false
$null = FigPh $lay 40 96 532 370
$null = Section $lay 592 96 328 175 'Sec1'; $null = Section $lay 592 291 328 175 'Sec2'
Source $lay

# 11 兩欄分段文字
$lay = NewLayout '兩欄分段文字' $false
$null = Section $lay 40 96 430 175 'Sec1'; $null = Section $lay 40 291 430 175 'Sec2'
$null = Section $lay 490 96 430 175 'Sec3'; $null = Section $lay 490 291 430 175 'Sec4'
Source $lay

# 12 只有標題
$lay = NewLayout '只有標題' $false; Source $lay
# 13 空白
$lay = NewLayout '空白' $false; (TitleOf $lay).Delete()

foreach ($o in $old) { $o.Delete() }

# footer defaults
foreach ($h in @($m) + @($m.CustomLayouts)) {
    try { $hf = $h.HeadersFooters; $hf.Footer.Visible = -1; $hf.Footer.Text = '〔文件編號〕　〔版次〕'; $hf.SlideNumber.Visible = -1 } catch { }
}

$pres.SaveAs("$OutDir\pxa_presentation_template.potx", 26)
"layouts: " + (@($m.CustomLayouts) | ForEach-Object { $_.Name }) -join ', '

# ================= demo deck =================
function L([string]$n) { foreach ($x in $m.CustomLayouts) { if ($x.Name -eq $n) { return $x } } }
function Fill($sl, [string]$name, [string]$text) { foreach ($s in $sl.Shapes) { if ($s.Name -like "$name*") { $s.TextFrame.TextRange.Text = $text; return $s } }; "  !! no shape $name on slide " + $sl.SlideIndex }
function Lv($s, [int[]]$levels) { for ($i = 0; $i -lt $levels.Count; $i++) { $s.TextFrame.TextRange.Paragraphs($i+1).IndentLevel = $levels[$i] } }
function Own($h) { $o = @(); foreach ($s in $h.Shapes) { if ($s.Type -eq 14 -and (1,13,15,16) -notcontains $s.PlaceholderFormat.Type) { $o += $s } }; return ,$o }
function Add([string]$n) {
    $lay = L $n; $sl = $pres.Slides.AddSlide($pres.Slides.Count + 1, $lay)
    $a = Own $lay; $b = Own $sl
    for ($i = 0; $i -lt $b.Count; $i++) { $b[$i].Name = $a[$i].Name }
    return $sl
}
function Names($sl) { "s" + $sl.SlideIndex + ": " + ((@($sl.Shapes) | ForEach-Object { $_.Name }) -join ' | ') }

$sl = Add '封面'
$sl.Shapes.Title.TextFrame.TextRange.Text = '推進分系統模型驗證結果'
$null = Fill $sl 'Subtitle' '技術審查｜檢核階段'; $null = Fill $sl 'Presenter' "〔單位〕`r〔報告人〕"; $null = Fill $sl 'DocId' '報告編號 XXX-TR-2026-001　v1.0　2026-11-23'

$sl = Add '結論頁'
$sl.Shapes.Title.TextFrame.TextRange.Text = '結論：五項驗證指標全部符合需求'
$i = 0; foreach ($d in @(@('2.1 %','最大推力誤差','需求 ≤ 5 %'), @('3.4 %','最大扭矩誤差','需求 ≤ 5 %'), @('0.7 %','穩態轉速誤差','需求 ≤ 2 %'))) { $i++; $s = Fill $sl "Stat$i" ($d -join "`r"); Lv $s 1,2,3 }
$s = Fill $sl 'Thesis' "論述主線`r推力模型與台架量測的誤差在需求範圍內`r五項驗證指標全部符合需求，最小餘裕 1.3 %`r是否以本模型進入下一階段，請審查會議裁定"; Lv $s 1,2,2,2
$null = Fill $sl 'Source' '來源：報告結論 C-3、C-4（數字為版型示意）'

$sl = Add '章節頁'
$sl.Shapes.Title.TextFrame.TextRange.Text = '驗證方法'
$null = Fill $sl 'ChapterNo' '02'; $null = Fill $sl 'ChapterLead' '以三種證據逐級驗證模型：自洽檢查、對規格書、對台架量測。'

$sl = Add '標題及內文'
$sl.Shapes.Title.TextFrame.TextRange.Text = '驗證方法：先分開看各次系統，再看整機'
$s = Fill $sl 'Body' "第一階段：各次系統以相同輸入做開迴路回放`r差值互不影響，也不經積分累積`r第二階段：整機模型自行積分，與參考軌跡逐點相減`r判定準則在比對前先定，不依結果調整"; Lv $s 1,2,1,2
$null = Fill $sl 'Source' '來源：報告第 2 章（內容為版型示意）'

$sl = Add '圖與數字卡'
$sl.Shapes.Title.TextFrame.TextRange.Text = '推力：模型與台架量測的誤差在需求範圍內'
foreach ($s in @($sl.Shapes)) { if ($Plot -and $s.Name -like 'Figure*') { $null = $sl.Shapes.AddPicture($plot, 0, -1, $s.Left, $s.Top, $s.Width, $s.Height) } }
$s = Fill $sl 'Stat1' "2.1 %`r最大推力誤差`r需求 ≤ 5 %"; Lv $s 1,2,3
$s = Fill $sl 'Stat2' "6 / 6`r量測點在需求內`r全轉速範圍"; Lv $s 1,2,3
$null = Fill $sl 'Note' '最大誤差出現在低轉速段。驗證資料與取參數的資料不同批。'
$null = Fill $sl 'Source' '來源：報告圖 4-2、表 4-1｜output\<單元>\thrust_validation.png（數字為版型示意）'

$sl = Add '圖與說明'
$sl.Shapes.Title.TextFrame.TextRange.Text = '轉速響應：上升時間與量測相符'
foreach ($s in @($sl.Shapes)) { if ($Plot -and $s.Name -like 'Figure*') { $null = $sl.Shapes.AddPicture($plot, 0, -1, $s.Left, $s.Top, $s.Width, $s.Height) } }
$s = Fill $sl 'Body' "步階指令下，模型與量測的上升時間差 6.2 %`r需求為 10 % 以內`r超越量兩者都小於 2 %"; Lv $s 1,2,1
$null = Fill $sl 'Source' '來源：報告圖 4-5（數字為版型示意）'

$sl = Add '表格'
$sl.Shapes.Title.TextFrame.TextRange.Text = '驗證指標：五項全部符合需求'
$rows = @(@('指標','需求','結果','餘裕','判定'), @('最大推力誤差','≤ 5 %','2.1 %','2.9 %','符合'), @('最大扭矩誤差','≤ 5 %','3.4 %','1.6 %','符合'), @('電流誤差','≤ 8 %','4.0 %','4.0 %','符合'), @('上升時間誤差','≤ 10 %','6.2 %','3.8 %','符合'), @('穩態轉速誤差','≤ 2 %','0.7 %','1.3 %','符合'))
$before = $sl.Shapes.Count
$ts = $sl.Shapes.AddTable(6, 5, 40, 96, 880, 280)
"  table: shapes before=$before after=" + $sl.Shapes.Count + " name=" + $ts.Name
for ($r = 1; $r -le 6; $r++) { for ($c = 1; $c -le 5; $c++) {
    $cell = $ts.Table.Cell($r, $c).Shape.TextFrame; $cell.TextRange.Text = $rows[$r-1][$c-1]; $cell.TextRange.Font.Size = 16; $cell.VerticalAnchor = 3
    if ($c -ge 2 -and $c -le 4) { $cell.TextRange.ParagraphFormat.Alignment = 3 }
} }
$null = Fill $sl 'Note' '最小餘裕出現在穩態轉速誤差（1.3 %）。'
$null = Fill $sl 'Source' '來源：報告表 4-3（數字為版型示意）'

$sl = Add '兩欄對照'
$sl.Shapes.Title.TextFrame.TextRange.Text = '已知差異：分為建模與邏輯兩類'
$s = Fill $sl 'Column40' "建模`r雙方採用不同的定義或公式`r差異量級小，可逐項說明來源"; Lv $s 1,2,2
$s = Fill $sl 'Column490' "邏輯`r狀態切換的時間點相差一至數個取樣點`r影響集中在切換瞬間"; Lv $s 1,2,2
$null = Fill $sl 'Source' '來源：報告第 5 章（內容為版型示意）'

$sl = Add '只有標題'
$sl.Shapes.Title.TextFrame.TextRange.Text = '只有標題：流程圖與卡片格自行排在這一頁'
$null = Fill $sl 'Source' '來源：〔報告圖表編號〕'

# ---- 表格樣式：炭灰表頭、斑馬紋、白色格線 ----
function StyleTable($tb) {
    for ($r = 1; $r -le $tb.Rows.Count; $r++) { for ($c = 1; $c -le $tb.Columns.Count; $c++) {
        $cell = $tb.Cell($r, $c); $f = $cell.Shape.Fill; $f.Visible = -1; $f.Solid()
        $tf = $cell.Shape.TextFrame.TextRange.Font
        if ($r -eq 1) { $f.ForeColor.ObjectThemeColor = $T2; $tf.Color.ObjectThemeColor = $BG1; $tf.Bold = -1 }
        else { $f.ForeColor.ObjectThemeColor = $(if ($r % 2 -eq 0) { $BG2 } else { $BG1 }); $tf.Color.ObjectThemeColor = $T1; $tf.Bold = 0 }
        foreach ($k in 1,2,3,4) { $bd = $cell.Borders($k); $bd.ForeColor.ObjectThemeColor = $BG1; $bd.Weight = 1 }
    } }
}
foreach ($x in $pres.Slides) { foreach ($s in $x.Shapes) { if ($s.HasTable) { StyleTable $s.Table } } }

# ---- 圖表：原生圖表，顏色取佈景主題 ----
function AddChart($sl, [int]$type, [string[]]$cats, [string[]]$names, $vals) {
    $fig = $null; foreach ($s in $sl.Shapes) { if ($s.Name -like 'Figure*') { $fig = $s } }
    $l = $fig.Left; $t = $fig.Top; $w = $fig.Width; $h = $fig.Height; $fig.Delete()
    if ($pres.Windows.Count -eq 0) { $win = $pres.NewWindow(); $win.WindowState = 2 }   # 原生圖表需要簡報有視窗
    $sh = $sl.Shapes.AddChart2(-1, $type, $l, $t, $w, $h, $true); $sh.Name = 'Chart'; $ch = $sh.Chart
    $ch.ChartData.Activate(); $wb = $ch.ChartData.Workbook; $ws = $wb.Worksheets.Item(1)
    $ws.Range('A1:F12').ClearContents() | Out-Null
    for ($j = 0; $j -lt $names.Count; $j++) { $ws.Cells.Item(1, $j + 2).Value2 = $names[$j] }
    for ($i = 0; $i -lt $cats.Count; $i++) {
        $ws.Cells.Item($i + 2, 1).Value2 = $cats[$i]
        for ($j = 0; $j -lt $names.Count; $j++) { $ws.Cells.Item($i + 2, $j + 2).Value2 = [double]$vals[$j][$i] }
    }
    $last = [char](65 + $names.Count)
    $ch.SetSourceData("='" + $ws.Name + "'!`$A`$1:`$" + $last + "`$" + ($cats.Count + 1))
    $wb.Close()
    $ch.HasTitle = 0; $ch.HasLegend = -1; $ch.Legend.Position = -4107
    $ch.ChartArea.Format.Fill.Visible = 0; $ch.ChartArea.Format.Line.Visible = 0
    $ch.ChartArea.Format.TextFrame2.TextRange.Font.Size = 11
    $ch.ChartArea.Format.TextFrame2.TextRange.Font.Fill.ForeColor.ObjectThemeColor = $A4
    $colors = $A1, $A3, $A4
    for ($j = 1; $j -le $names.Count; $j++) { $se = $ch.SeriesCollection($j); $se.Format.Fill.Solid(); $se.Format.Fill.ForeColor.ObjectThemeColor = $colors[$j-1]; $se.Format.Line.Visible = 0 }
    $ch.ChartGroups(1).GapWidth = 90
    $ch.Axes(2).MajorGridlines.Format.Line.ForeColor.ObjectThemeColor = $A5; $ch.Axes(2).MajorGridlines.Format.Line.Weight = 0.75
    $ch.Axes(2).Format.Line.Visible = 0; $ch.Axes(1).Format.Line.ForeColor.ObjectThemeColor = $A4
    return $sh
}
# ---- 圖形：流程圖用的方塊與文字 ----
function Box($sl, [int]$shape, $l, $t, $w, $h, [int]$fill, [string]$text, [single]$size, [int]$bold, [int]$color) {
    $s = $sl.Shapes.AddShape($shape, $l, $t, $w, $h); $s.Line.Visible = 0
    if ($fill -gt 0) { $s.Fill.Solid(); $s.Fill.ForeColor.ObjectThemeColor = $fill } else { $s.Fill.Visible = 0 }
    $s.TextFrame.WordWrap = -1; $s.TextFrame.MarginLeft = 6; $s.TextFrame.MarginRight = 6; $s.TextFrame.MarginTop = 2; $s.TextFrame.MarginBottom = 2
    $tr = $s.TextFrame.TextRange; $tr.Text = $text; $tr.Font.Size = $size; $tr.Font.Bold = $bold; $tr.Font.Color.ObjectThemeColor = $color
    $tr.ParagraphFormat.Alignment = 2; $s.TextFrame.VerticalAnchor = 3
    return $s
}
function Ln($sl, $x1, $y1, $x2, $y2) { $c = $sl.Shapes.AddLine($x1, $y1, $x2, $y2); $c.Line.ForeColor.ObjectThemeColor = $A4; $c.Line.Weight = 1; return $c }

$sl = Add '編號卡與結語'
$sl.Shapes.Title.TextFrame.TextRange.Text = '驗證方法：先分開看各次系統，再看整機'
$s = Fill $sl 'Card40' "01`r第一階段：各次系統以相同輸入做開迴路回放`r差值互不影響，也不經積分累積"; Lv $s 1,2,3
$s = Fill $sl 'Card490' "02`r第二階段：整機模型自行積分，與參考軌跡逐點相減`r誤差會累積，用來看整體行為"; Lv $s 1,2,3
$null = Fill $sl 'Statement' '判定準則在比對前先定，不依結果調整'
$null = Fill $sl 'Source' '來源：報告第 2 章（內容為版型示意）'

$sl = Add '圖與分段文字'
$sl.Shapes.Title.TextFrame.TextRange.Text = '試驗配置：讓測試條件與量測鏈可重現'
$s = Fill $sl 'Sec1' "配置與版本`r〔設備／序號／校正日期〕`r〔軟硬體版本〕"; Lv $s 1,2,2
$s = Fill $sl 'Sec2' "試驗條件`r〔環境／取樣率／工況〕`r〔重複次數／資料批次〕"; Lv $s 1,2,2
$null = Fill $sl 'Source' '來源：〔報告圖表編號〕（內容為版型示意）'

$sl = Add '兩欄分段文字'
$sl.Shapes.Title.TextFrame.TextRange.Text = '模型假設與適用範圍必須明確'
$s = Fill $sl 'Sec1' "核心方程式`r〔方程式及編號〕`r〔符號定義、單位與參數來源〕"; Lv $s 1,2,2
$s = Fill $sl 'Sec2' "假設與限制`r〔簡化假設〕`r〔有效工況與不適用情境〕"; Lv $s 1,2,2
$s = Fill $sl 'Sec3' "參數管理`r〔參數名稱／數值／單位〕`r〔來源與辨識方法〕"; Lv $s 1,2,2
$s = Fill $sl 'Sec4' "版本與變更`r〔版本與變更紀錄〕`r〔適用的模型等級〕"; Lv $s 1,2,2
$null = Fill $sl 'Source' '來源：〔報告章節〕（內容為版型示意）'

$cats = '推力','扭矩','電流','上升時間','穩態轉速'
$sl = Add '圖與數字卡'
$sl.Shapes.Title.TextFrame.TextRange.Text = '驗證儀表板：需求門檻、結果與判定'
$null = AddChart $sl 51 $cats @('需求 (%)','結果 (%)') @(@(5,5,8,10,2), @(2.1,3.4,4.0,6.2,0.7))
$s = Fill $sl 'Stat1' "5 / 5`r符合需求`r五項指標"; Lv $s 1,2,3
$s = Fill $sl 'Stat2' "1.3 %`r最小餘裕`r穩態轉速誤差"; Lv $s 1,2,3
$null = Fill $sl 'Note' '五項指標都在需求內；最小的絕對餘裕在穩態轉速。'
$null = Fill $sl 'Source' '來源：報告表 4-3（數字為版型示意）'

$sl = Add '圖與說明'
$sl.Shapes.Title.TextFrame.TextRange.Text = '需求使用率：各指標已使用與剩餘的餘裕'
$null = AddChart $sl 53 $cats @('已使用 (%)','剩餘 (%)') @(@(42,68,50,62,35), @(58,32,50,38,65))
$s = Fill $sl 'Body' "扭矩誤差的使用率最高，68 %`r使用率＝結果 ÷ 需求上限`r不同於百分點的絕對餘裕"; Lv $s 1,2,2
$null = Fill $sl 'Source' '來源：報告表 4-3（數字為版型示意）'

$sl = Add '只有標題'
$sl.Shapes.Title.TextFrame.TextRange.Text = '工程驗證流程：五個階段與審查關卡'
$st = @(@('需求定義',"確認驗證範圍`r建立判定準則",'需求基線'), @('模型建立',"建立模型與假設`r確認輸入參數",'模型版本'), @('試驗準備',"配置設備與工況`r確認量測方法",'試驗計畫'), @('比對分析',"比較模型與實測`r分析誤差與餘裕",'驗證紀錄'), @('審查裁定',"確認符合性`r處理未結事項",'審查結論'))
for ($i = 0; $i -lt 5; $i++) {
    $x = 40 + 180 * $i; $hd = $(if ($i -eq 4) { $T2 } else { $A1 })
    $null = Box $sl 1 $x 130 160 44 $hd $st[$i][0] 18 -1 $BG1
    $b = Box $sl 1 $x 174 160 170 $BG2 $st[$i][1] 14 0 $T1; $b.TextFrame.VerticalAnchor = 1; $b.TextFrame.MarginTop = 20
    $null = Box $sl 1 $x 300 160 30 0 $st[$i][2] 14 -1 $A1
    $c = Box $sl 9 ($x + 64) 104 32 32 $T2 ('0' + ($i + 1)) 12 -1 $BG1; $c.TextFrame.WordWrap = 0; $c.TextFrame.MarginLeft = 0; $c.TextFrame.MarginRight = 0
    if ($i -lt 4) { $a = Ln $sl ($x + 160) 152 ($x + 180) 152; $a.Line.EndArrowheadStyle = 2 }
}
$n = Box $sl 1 40 372 880 56 $T2 '關卡原則：判定準則在比對前確立；未通過關卡則回到前一階段' 16 -1 $BG1
$null = Fill $sl 'Source' '來源：〔報告章節〕（內容為版型示意）'

$sl = Add '只有標題'
$sl.Shapes.Title.TextFrame.TextRange.Text = '驗證策略：由共同需求分流至三種證據'
$null = Box $sl 1 40 216 200 80 $T2 '共同驗證需求' 18 -1 $BG1
$null = Ln $sl 240 256 280 256; $null = Ln $sl 280 151 280 361
$rows3 = @(@('01　自洽檢查','確認模型內部一致性','模型檢查紀錄',$A1), @('02　對規格書','確認參數與規格限制','規格追溯紀錄',$A2), @('03　對台架量測','比較實測與模型輸出','試驗驗證紀錄',$T2))
for ($i = 0; $i -lt 3; $i++) {
    $y = 120 + 105 * $i
    $a = Ln $sl 280 ($y + 31) 310 ($y + 31)
    $null = Box $sl 51 310 $y 300 62 $rows3[$i][3] $rows3[$i][0] 18 -1 $BG1
    $d = Box $sl 1 640 $y 280 34 0 $rows3[$i][1] 16 -1 $T1; $d.TextFrame.TextRange.ParagraphFormat.Alignment = 1
    $d = Box $sl 1 640 ($y + 32) 280 26 0 $rows3[$i][2] 14 0 $A1; $d.TextFrame.TextRange.ParagraphFormat.Alignment = 1
}
$n = Box $sl 1 40 410 880 56 $T2 '三類證據互補，不以單一證據取代完整驗證' 16 -1 $BG1
$null = Fill $sl 'Source' '來源：〔報告章節〕（內容為版型示意）'

$pres.SaveCopyAs("$OutDir\pxa_presentation_demo.pptx")
$pres.Saved = -1
$pres.Close()
Set-ThemeHantFont "$OutDir\pxa_presentation_template.potx"
Set-ThemeHantFont "$OutDir\pxa_presentation_demo.pptx"
'done'
