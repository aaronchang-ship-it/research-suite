# -*- coding: utf-8 -*-
"""流程時序圖產生器：由一份 JSON 訊息清單產生 PlantUML 原始碼、SVG 與可貼進 README.html 的片段。

只用 Python 標準函式庫，不需要 Java、PlantUML 或 Graphviz。SVG 依 PlantUML 時序圖的慣例繪製
（上下兩排參與者、垂直虛線 lifeline、訊息箭頭、loop / alt / opt 外框、分隔帶、note），配色照 pxa-diagram。

用法：
  python make_sequence_svg.py <spec.json> [輸出資料夾]

產出（預設放在 spec.json 的資料夾）：
  <name>.puml             PlantUML 原始碼，每張圖一段 @startuml（未經 PlantUML 驗證時，在回報中說明）
  <name>_<key>.svg        每張圖一個 SVG
  <name>_fragment.html    <figure> ＋ 可摺疊的 puml 原始碼，整段貼進 README.html 的章節

spec.json 的格式見同資料夾的 sequence_example.json：
  name      輸出檔名的前綴
  diagrams  圖的清單；每張圖有 key、name、title、caption、parts、events
  parts     參與者：[代號, PlantUML 種類, 角色, [名稱各行]]
            種類：actor / participant / database；角色：dec / core / script / model / data / dlv
  events    由上而下的事件：
            ["msg", 起, 迄, 文字]     實線：呼叫或傳遞；起 == 迄 為自我呼叫
            ["ret", 起, 迄, 文字]     虛線：回傳
            ["note", 起, 迄, 文字]    note over 起, 迄
            ["ref", 起, 迄, 文字]     ref over 起, 迄
            ["div", 文字]             == 分隔 ==
            ["loop" | "alt" | "opt", 條件]、["else", 條件]、["end"]
            文字以 \n 換行。
"""
import html
import json
import os
import sys

DIAGRAMS = []

# ---------------------------------------------------------------- PlantUML
PUML_COLOR = {"script": "#C9DFF5", "model": "#C3E6B6", "core": "#DBD7F1",
              "dlv": "#DBD7F1", "data": "#FDE39E", "dec": "#EDEDED"}


def puml_text(s):
    """PlantUML 文字：換行寫成 \\n；路徑的反斜線若後面接 n、t、r、l 會被當成跳脫，改寫成 <U+005C>。"""
    out = []
    for i, ch in enumerate(s):
        if ch == "\n":
            out.append("\\n")
        elif ch == "\\":
            nxt = s[i + 1] if i + 1 < len(s) else ""
            out.append("<U+005C>" if nxt in "ntrl" else "\\")
        else:
            out.append(ch)
    return "".join(out)


def make_puml():
    lines = [
        "' 流程時序圖（PlantUML）",
        "' 由 make_sequence_svg.py 從 JSON 訊息清單產生；要改內容請改 JSON 後重跑。",
        "' 每張圖一段 @startuml … @enduml。",
        "' 路徑中的反斜線若後面接 n、t、r、l，寫成 <U+005C>，避免被當成換行或定位字元。",
        "",
    ]
    for d in DIAGRAMS:
        lines.append("@startuml " + d["name"])
        lines.append("title " + d["title"])
        lines.append("skinparam shadowing false")
        lines.append("skinparam defaultFontName \"Microsoft JhengHei\"")
        lines.append("skinparam sequenceMessageAlign center")
        lines.append("")
        for alias, kind, role, name in d["parts"]:
            lines.append('%s "%s" as %s %s' % (
                kind, puml_text("\n".join(name)), alias, PUML_COLOR[role]))
        lines.append("")
        depth = 0
        for ev in d["events"]:
            pad = "  " * depth
            t = ev[0]
            if t == "msg":
                lines.append("%s%s -> %s : %s" % (pad, ev[1], ev[2], puml_text(ev[3])))
            elif t == "ret":
                lines.append("%s%s --> %s : %s" % (pad, ev[1], ev[2], puml_text(ev[3])))
            elif t == "note":
                tgt = ev[1] if ev[1] == ev[2] else "%s, %s" % (ev[1], ev[2])
                lines.append("%snote over %s : %s" % (pad, tgt, puml_text(ev[3])))
            elif t == "ref":
                lines.append("%sref over %s, %s : %s" % (pad, ev[1], ev[2], puml_text(ev[3])))
            elif t == "div":
                lines.append("%s== %s ==" % (pad, ev[1]))
            elif t in ("loop", "alt", "opt"):
                lines.append("%s%s %s" % (pad, t, ev[1]))
                depth += 1
            elif t == "else":
                lines.append("%selse %s" % ("  " * (depth - 1), ev[1]))
            elif t == "end":
                depth -= 1
                lines.append("  " * depth + "end")
        lines.append("@enduml")
        lines.append("")
    return "\n".join(lines)


# ---------------------------------------------------------------- SVG
FS = 12          # 訊息文字
LH = 15          # 行高
FS_P = 13        # 參與者名稱
MIN_GAP = 90
STYLE = """
    .bg{fill:#FFFFFF}
    .bx{stroke-width:1.6}
    .data{fill:#FDE39E;stroke:#B5892B}
    .model{fill:#C3E6B6;stroke:#4F9A44}
    .core{fill:#5B4AA8;stroke:#3F3380}
    .dlv{fill:#DBD7F1;stroke:#5B4AA8}
    .script{fill:#C9DFF5;stroke:#3F78B5}
    .dec{fill:#EDEDED;stroke:#7F7F7F}
    .flag{fill:#FBDCD6;stroke:#B5433A}
    .note{fill:#FDF4E0;stroke:#B5892B;stroke-width:1}
    .refb{fill:#F2F0FC;stroke:#5B4AA8;stroke-width:1.2}
    .frame{fill:none;stroke:#7F72C0;stroke-width:1.4}
    .els{fill:none;stroke:#7F72C0;stroke-width:1.2;stroke-dasharray:6 4}
    .life{fill:none;stroke:#3A3A3A;stroke-width:1;stroke-dasharray:5 4;opacity:.5}
    .dvl{stroke:#1B2733;stroke-width:1}
    .dvb{fill:#FFFFFF;stroke:#1B2733;stroke-width:1.2}
    .t1{font-size:13px;font-weight:700;fill:#1B2733;text-anchor:middle}
    .t2{font-size:11.5px;fill:#1B2733;text-anchor:middle}
    .inv{fill:#FFFFFF}
    .m{font-size:12px;fill:#1B2733;paint-order:stroke;stroke:#FFFFFF;stroke-width:4px;stroke-linejoin:round}
    .mc{text-anchor:middle}
    .nt{font-size:12px;fill:#1B2733}
    .fk{font-size:12px;font-weight:700;fill:#1B2733}
    .fc{font-size:12px;font-weight:700;fill:#3F3380;paint-order:stroke;stroke:#FFFFFF;stroke-width:4px;stroke-linejoin:round}
    .th{font-size:12.5px;font-weight:700;fill:#1B2733;text-anchor:middle}
    .e{fill:none;stroke:#3A3A3A;stroke-width:1.5}
    .e2{fill:none;stroke:#3A3A3A;stroke-width:1.5;stroke-dasharray:6 4}
    .lg{font-size:12px;fill:#1B2733}
"""


LEGEND_NAME = {"dec": "設計者（人工）", "core": "本圖的主腳本", "script": "腳本與函式",
               "model": "Simulink 模型", "data": "資料與 .mat", "dlv": "產出與測試階段"}
LEGEND_FRAME = "loop、alt、opt、ref 外框的標籤"


def tw(s, size=FS, bold=False):
    """估計文字寬度（px），取偏寬的值。"""
    w = 0.0
    for ch in s:
        o = ord(ch)
        if o >= 0x2E80 or ch in "→←↔·…":
            w += 1.0
        elif ch in "mMW@":
            w += 0.88
        elif ch in "ilI.,:;|'!()[]{} /":
            w += 0.32
        elif ch.isupper():
            w += 0.66
        elif ch.isdigit():
            w += 0.56
        elif ch in "_-=<>+*":
            w += 0.56
        else:
            w += 0.53
    return w * size * (1.08 if bold else 1.02)


def wrap(text, maxw):
    """依寬度斷行；優先斷在全形標點之後，其次在空白。保留原有的 \\n。"""
    out = []
    for para in text.split("\n"):
        cur = ""
        for tok in tokenize(para):
            if cur and tw(cur + tok) > maxw:
                out.append(cur.rstrip())
                cur = tok.lstrip()
            else:
                cur += tok
        out.append(cur.rstrip())
    return out


def tokenize(s):
    toks, cur = [], ""
    for ch in s:
        cur += ch
        if ch in "、；，。）":
            toks.append(cur)
            cur = ""
    if cur:
        toks.append(cur)
    return toks


def esc(s):
    return html.escape(s, quote=False)


def text_block(x, y, lines, cls, anchor=None):
    """多行文字；y 是第一行基線。"""
    a = ' text-anchor="%s"' % anchor if anchor else ""
    if len(lines) == 1:
        return '<text class="%s" x="%.1f" y="%.1f"%s>%s</text>' % (cls, x, y, a, esc(lines[0]))
    sp = "".join('<tspan x="%.1f" y="%.1f">%s</tspan>' % (x, y + i * LH, esc(l))
                 for i, l in enumerate(lines))
    return '<text class="%s"%s>%s</text>' % (cls, a, sp)


def render(d, uid):
    parts, events = d["parts"], d["events"]
    n = len(parts)
    idx = {p[0]: i for i, p in enumerate(parts)}

    # 參與者方塊
    pw = [max(tw(l, FS_P if k == 0 else 11.5, k == 0) for k, l in enumerate(p[3])) + 26
          for p in parts]
    ph = 24 + 16 * max(len(p[3]) for p in parts)

    # 巢狀深度
    depth, maxdepth = 0, 0
    for ev in events:
        if ev[0] in ("loop", "alt", "opt"):
            depth += 1
            maxdepth = max(maxdepth, depth)
        elif ev[0] == "end":
            depth -= 1
    inset = 8 * maxdepth

    gaps = [max(MIN_GAP, (pw[i] + pw[i + 1]) / 2 + 22) for i in range(n - 1)]
    left = pw[0] / 2 + 12 + inset
    right = pw[-1] / 2 + 12 + inset

    def need(i, j, w):
        """欄 i 到欄 j 之間至少要 w 寬；不足就平均加到其間的間距。"""
        cur = sum(gaps[i:j])
        if cur < w:
            add = (w - cur) / (j - i)
            for k in range(i, j):
                gaps[k] += add

    SELF_W = 200     # 自我呼叫文字的斷行寬度
    laid = []        # (事件, 斷行後的文字)
    for ev in events:
        t = ev[0]
        if t in ("msg", "ret"):
            a, b = idx[ev[1]], idx[ev[2]]
            if a == b:
                lines = wrap(ev[3], SELF_W)
                w = max(tw(l) for l in lines) + 44
                if a < n - 1:
                    need(a, a + 1, w + 8)
                else:
                    right = max(right, w + 8 + inset)
            else:
                i, j = min(a, b), max(a, b)
                # 斷行寬度：先看現有跨距，至少 200
                lines = wrap(ev[3], max(sum(gaps[i:j]) - 28, 200 + 70 * (j - i - 1)))
                need(i, j, max(tw(l) for l in lines) + 28)
            laid.append((ev, lines))
        elif t in ("note", "ref"):
            a, b = idx[ev[1]], idx[ev[2]]
            i, j = min(a, b), max(a, b)
            lines = wrap(ev[3], max(sum(gaps[i:j]) + 20, 240))
            w = max(tw(l) for l in lines) + 24
            if i == j:
                if i > 0:
                    need(i - 1, i, w / 2 + 10)
                else:
                    left = max(left, w / 2 + 8 + inset)
                if i < n - 1:
                    need(i, i + 1, w / 2 + 10)
                else:
                    right = max(right, w / 2 + 8 + inset)
            else:
                need(i, j, w - 48)
            laid.append((ev, lines))
        else:
            laid.append((ev, None))

    xs = [left]
    for g in gaps:
        xs.append(xs[-1] + g)
    W = xs[-1] + right
    # 外框與分隔帶的標題要放得下
    for ev in events:
        if ev[0] in ("loop", "alt", "opt", "else"):
            W = max(W, tw(ev[1], FS, True) + 90 + 2 * inset)
        elif ev[0] == "div":
            W = max(W, tw(ev[1], 12.5, True) + 80 + 2 * inset)
    # 圖例要放得下
    lw = 10 + sum(34 + int(tw(LEGEND_NAME[r])) + 22 for r in LEGEND_NAME
                  if any(p[2] == r for p in parts))
    lw += sum(42 + int(tw(t)) + 22 for t in ("呼叫或傳遞", "回傳")) + 34 + tw(LEGEND_FRAME) + 10
    W = max(W, lw)
    W = int((W + 9) // 10 * 10)

    body = []        # 訊息、note、分隔帶
    frames = []      # 外框
    stack = []
    top = 10
    y = top + ph + 18
    depth = 0
    for ev, lines in laid:
        t = ev[0]
        if t in ("msg", "ret"):
            a, b = idx[ev[1]], idx[ev[2]]
            cls = "e" if t == "msg" else "e2"
            mk = "ah" if t == "msg" else "ao"
            if a == b:
                x = xs[a]
                h = max(22, LH * len(lines) - 2)
                y0 = y + 4
                body.append('<path class="%s" d="M%.1f,%.1f H%.1f V%.1f H%.1f" marker-end="url(#%s%s)"/>'
                            % (cls, x, y0, x + 30, y0 + h, x + 3, mk, uid))
                ty = y0 + h / 2 - LH * (len(lines) - 1) / 2 + 4
                body.append(text_block(x + 38, ty, lines, "m"))
                y = y0 + h + 14
            else:
                ya = y + LH * len(lines) + 4
                body.append(text_block((xs[a] + xs[b]) / 2, y + 11, lines, "m mc"))
                x2 = xs[b] - 3 if b > a else xs[b] + 3
                body.append('<path class="%s" d="M%.1f,%.1f H%.1f" marker-end="url(#%s%s)"/>'
                            % (cls, xs[a], ya, x2, mk, uid))
                y = ya + 14
        elif t in ("note", "ref"):
            a, b = idx[ev[1]], idx[ev[2]]
            i, j = min(a, b), max(a, b)
            w = max(tw(l) for l in lines) + 24
            if i == j:
                x0, x1 = xs[i] - w / 2, xs[i] + w / 2
            else:
                x0, x1 = xs[i] - 24, xs[j] + 24
            if t == "note":
                h = LH * len(lines) + 12
                body.append('<rect class="note" x="%.1f" y="%.1f" width="%.1f" height="%.1f" rx="4"/>'
                            % (x0, y, x1 - x0, h))
                body.append(text_block((x0 + x1) / 2, y + 17, lines, "nt", "middle"))
            else:
                h = LH * len(lines) + 30
                body.append('<rect class="refb" x="%.1f" y="%.1f" width="%.1f" height="%.1f" rx="4"/>'
                            % (x0, y, x1 - x0, h))
                body.append('<rect class="bx flag" x="%.1f" y="%.1f" width="36" height="18" rx="4"/>' % (x0, y))
                body.append('<text class="fk" x="%.1f" y="%.1f" text-anchor="middle">ref</text>' % (x0 + 18, y + 13))
                body.append(text_block((x0 + x1) / 2, y + 33, lines, "nt", "middle"))
            y += h + 14
        elif t == "div":
            y += 4
            l, r = 8 + 8 * depth + 4, W - 8 - 8 * depth - 4
            bw = tw(ev[1], 12.5, True) + 28
            body.append('<rect class="bg" x="%.1f" y="%.1f" width="%.1f" height="5"/>' % (l, y + 9.5, r - l))
            body.append('<path class="dvl" d="M%.1f,%.1f H%.1f M%.1f,%.1f H%.1f"/>'
                        % (l, y + 9.5, r, l, y + 14.5, r))
            body.append('<rect class="dvb" x="%.1f" y="%.1f" width="%.1f" height="24" rx="4"/>'
                        % (W / 2 - bw / 2, y, bw))
            body.append('<text class="th" x="%.1f" y="%.1f">%s</text>' % (W / 2, y + 16.5, esc(ev[1])))
            y += 24 + 14
        elif t in ("loop", "alt", "opt"):
            stack.append((t, ev[1], y, depth))
            depth += 1
            y += 30
        elif t == "else":
            l, r = 8 + 8 * (depth - 1), W - 8 - 8 * (depth - 1)
            y += 2
            frames.append('<path class="els" d="M%.1f,%.1f H%.1f"/>' % (l, y, r))
            frames.append('<text class="fc" x="%.1f" y="%.1f">[%s]</text>' % (l + 10, y + 16, esc(ev[1])))
            y += 28
        elif t == "end":
            kind, label, y0, dd = stack.pop()
            depth -= 1
            l, r = 8 + 8 * dd, W - 8 - 8 * dd
            y += 2
            frames.append('<rect class="frame" x="%.1f" y="%.1f" width="%.1f" height="%.1f" rx="4"/>'
                          % (l, y0, r - l, y - y0))
            kw = tw(kind, FS, True) + 16
            frames.append('<path class="bx flag" d="M%.1f,%.1f H%.1f V%.1f L%.1f,%.1f H%.1f Z"/>'
                          % (l, y0, l + kw, y0 + 13, l + kw - 7, y0 + 20, l))
            frames.append('<text class="fk" x="%.1f" y="%.1f">%s</text>' % (l + 8, y0 + 14, kind))
            frames.append('<text class="fc" x="%.1f" y="%.1f">[%s]</text>' % (l + kw + 8, y0 + 14, esc(label)))
            y += 12

    ybot = y + 6
    legend_y = ybot + ph + 22
    H = int((legend_y + 16 + 10 + 9) // 10 * 10)

    o = []
    o.append('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %d %d" width="%d" height="%d" '
             'font-family="\'Noto Sans TC\',\'Microsoft JhengHei\',sans-serif" role="img">' % (W, H, W, H))
    o.append("<title>%s</title>" % esc(d["title"]))
    o.append("<style>%s</style>" % STYLE)
    o.append('<defs>'
             '<marker id="ah%s" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="8" markerHeight="8" orient="auto-start-reverse"><path d="M0,0 L10,5 L0,10 z" fill="#3A3A3A"/></marker>'
             '<marker id="ao%s" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="8" markerHeight="8" orient="auto-start-reverse"><path d="M0,0.5 L9,5 L0,9.5" fill="none" stroke="#3A3A3A" stroke-width="1.6"/></marker>'
             '</defs>' % (uid, uid))
    o.append('<rect class="bg" x="0" y="0" width="%d" height="%d"/>' % (W, H))
    for x in xs:
        o.append('<path class="life" d="M%.1f,%.1f V%.1f"/>' % (x, top + ph, ybot))
    o.extend(frames)
    o.extend(body)
    for yy in (top, ybot):
        for i, p in enumerate(parts):
            role, name = p[2], p[3]
            inv = " inv" if role == "core" else ""
            o.append('<rect class="bx %s" x="%.1f" y="%.1f" width="%.1f" height="%d" rx="10"/>'
                     % (role, xs[i] - pw[i] / 2, yy, pw[i], ph))
            ty = yy + ph / 2 + 5 - 8 * (len(name) - 1)
            for k, l in enumerate(name):
                o.append('<text class="%s%s" x="%.1f" y="%.1f">%s</text>'
                         % ("t1" if k == 0 else "t2", inv, xs[i], ty + 16 * k, esc(l)))

    # 圖例：只列這張圖用到的角色
    names = LEGEND_NAME
    used = [r for r in ("dec", "core", "script", "model", "data", "dlv")
            if any(p[2] == r for p in parts)]
    lx = 10
    o.append('<g transform="translate(0,%d)">' % legend_y)
    for r in used:
        o.append('<rect class="bx %s" x="%d" y="0" width="26" height="16" rx="4"/>' % (r, lx))
        o.append('<text class="lg" x="%d" y="13">%s</text>' % (lx + 34, names[r]))
        lx += 34 + int(tw(names[r])) + 22
    o.append('<path class="e" d="M%d,8 H%d" marker-end="url(#ah%s)"/>' % (lx, lx + 34, uid))
    o.append('<text class="lg" x="%d" y="13">呼叫或傳遞</text>' % (lx + 42))
    lx += 42 + int(tw("呼叫或傳遞")) + 22
    o.append('<path class="e2" d="M%d,8 H%d" marker-end="url(#ao%s)"/>' % (lx, lx + 34, uid))
    o.append('<text class="lg" x="%d" y="13">回傳</text>' % (lx + 42))
    lx += 42 + int(tw("回傳")) + 22
    o.append('<rect class="bx flag" x="%d" y="0" width="26" height="16" rx="4"/>' % lx)
    o.append('<text class="lg" x="%d" y="13">%s</text>' % (lx + 34, LEGEND_FRAME))
    o.append("</g>")
    o.append("</svg>")
    return "\n".join(o), W, H


# ---------------------------------------------------------------- 草稿頁


# ---------------------------------------------------------------- 片段
def make_fragment(svgs, puml):
    out = []
    for d, (svg, w, h) in zip(DIAGRAMS, svgs):
        svg = svg.replace('role="img">', 'role="img" style="display:block;width:100%%;min-width:%dpx;height:auto">'
                          % min(w, 1200), 1)
        out.append('<figure>\n<div class="scroll">\n%s\n</div>\n<figcaption>%s</figcaption>\n</figure>'
                   % (svg, d.get("caption", html.escape(d["title"]))))
    out.append('<details>\n<summary>PlantUML 原始碼（日後可用 PlantUML 重繪）</summary>\n'
               '<pre style="overflow-x:auto;background:var(--code);border-radius:8px;padding:10px 14px;'
               "font:12.5px/1.6 Consolas,'Cascadia Mono',monospace\">%s</pre>\n</details>"
               % html.escape(puml, quote=False))
    return "\n".join(out) + "\n"


def main():
    if len(sys.argv) < 2:
        print(__doc__)
        sys.exit(1)
    spec_path = os.path.abspath(sys.argv[1])
    out_dir = os.path.abspath(sys.argv[2]) if len(sys.argv) > 2 else os.path.dirname(spec_path)
    with open(spec_path, encoding="utf-8") as f:
        spec = json.load(f)
    name = spec["name"]
    DIAGRAMS.extend(spec["diagrams"])
    puml = make_puml()
    with open(os.path.join(out_dir, name + ".puml"), "w", encoding="utf-8", newline="\n") as f:
        f.write(puml)
    svgs = []
    for k, d in enumerate(DIAGRAMS):
        svg, w, h = render(d, str(k))
        svgs.append((svg, w, h))
        with open(os.path.join(out_dir, "%s_%s.svg" % (name, d["key"])), "w", encoding="utf-8", newline="\n") as f:
            f.write(svg)
        print("%s  %d x %d" % (d["key"], w, h))
    with open(os.path.join(out_dir, name + "_fragment.html"), "w", encoding="utf-8", newline="\n") as f:
        f.write(make_fragment(svgs, puml))


if __name__ == "__main__":
    main()
