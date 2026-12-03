#!/usr/bin/env python3
"""產生簡報封面與章節頁用的玉山等高線圖層（透明底 PNG）。

用法:
    python build_topo.py <輸出資料夾> [--cache <圖磚暫存資料夾>]

資料來源：AWS Terrain Tiles（Mapzen terrarium 格式的公開高程圖磚），
第 13 級、玉山主峰周邊 4 x 4 張，每像素約 17.5 m。需要網路（已有暫存時不重抓）、
numpy、matplotlib、Pillow。

產出:
    topo_cover.png    封面：等高線＋由底色逐層過渡到灰藍的山體
    topo_chapter.png  章節頁：只有等高線
兩張都是 1920 x 1080，左側往標題方向淡出；主峰落在版面 (0.80, 0.50) 處，
即 960 x 540 pt 投影片上的 (768, 270)，build_template.ps1 的主峰標記依此定位。
"""
import argparse
import math
import os
import tempfile
import urllib.request

import numpy as np
from PIL import Image
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.colors import BoundaryNorm, LinearSegmentedColormap

URL = "https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{z}/{x}/{y}.png"
ZOOM, XS, YS = 13, range(6847, 6851), range(3545, 3549)
PEAK_LAT, PEAK_LON = 23.4700, 120.9572      # 玉山主峰
W, H = 1920, 1080                            # 投影片 960 x 540 pt 的兩倍
SPAN_KM = 9.0                                # 版面寬度對應的實地距離
PEAK_XY = (0.80, 0.50)                       # 主峰在版面上的位置（比例）
UP = 3                                       # 高程放大倍數（讓等高線平滑）
BACKGROUND = "#35363A"                       # pxa-cis color.primary（深色頁底色）
TINT = [BACKGROUND, "#313D52", "#2E4670", "#34558C", "#4A6AA0", "#6F88B4"]
TINT_FROM = 2500                             # 山體自此高度開始著色（m）


def load_dem(cache):
    """下載（或讀暫存）圖磚並拼成高程陣列（m）。"""
    os.makedirs(cache, exist_ok=True)
    dem = np.zeros((256 * len(YS), 256 * len(XS)))
    for i, x in enumerate(XS):
        for j, y in enumerate(YS):
            path = os.path.join(cache, f"{ZOOM}_{x}_{y}.png")
            if not os.path.exists(path):
                urllib.request.urlretrieve(URL.format(z=ZOOM, x=x, y=y), path)
            a = np.asarray(Image.open(path).convert("RGB")).astype(float)
            dem[j * 256:(j + 1) * 256, i * 256:(i + 1) * 256] = (
                a[..., 0] * 256 + a[..., 1] + a[..., 2] / 256 - 32768)
    return dem


def locate_peak(dem):
    """由經緯度換算主峰的像素位置，並取附近的最高點。"""
    n = 2 ** ZOOM
    px = ((PEAK_LON + 180) / 360 * n - XS[0]) * 256
    py = ((1 - math.asinh(math.tan(math.radians(PEAK_LAT))) / math.pi) / 2 * n - YS[0]) * 256
    r = 12
    win = dem[int(py) - r:int(py) + r, int(px) - r:int(px) + r]
    jj, ii = np.unravel_index(win.argmax(), win.shape)
    mpp = 40075016.686 * math.cos(math.radians(PEAK_LAT)) / n / 256
    return int(px) - r + ii, int(py) - r + jj, mpp


def smooth(dem):
    big = np.asarray(Image.fromarray(dem.astype(np.float32)).resize(
        (dem.shape[1] * UP, dem.shape[0] * UP), Image.BICUBIC))
    ker = np.ones(5) / 5
    for _ in range(2):
        big = np.apply_along_axis(lambda v: np.convolve(v, ker, mode="same"), 0, big)
        big = np.apply_along_axis(lambda v: np.convolve(v, ker, mode="same"), 1, big)
    return big


def render(big, pkx, pky, mpp, out, tint):
    wpx = SPAN_KM * 1000 / mpp
    hpx = wpx * H / W
    x0, y0 = pkx - PEAK_XY[0] * wpx, pky - PEAK_XY[1] * hpx
    fig = plt.figure(figsize=(W / 200, H / 200), dpi=200)
    ax = fig.add_axes([0, 0, 1, 1])
    ax.axis("off")
    fig.patch.set_alpha(0)
    ax.patch.set_alpha(0)
    ext = [0, big.shape[1], big.shape[0], 0]
    levels = np.arange(1200, 4000, 50)
    minor = [v for v in levels if v % 500]
    major = [v for v in levels if not v % 500]
    if tint:
        lv = np.arange(TINT_FROM, 4000, 50)
        cmap = LinearSegmentedColormap.from_list("mountain", TINT, N=len(lv))
        ax.contourf(big, levels=lv, cmap=cmap, norm=BoundaryNorm(lv, cmap.N),
                    extent=ext, origin="upper", antialiased=True)
        ax.contour(big, levels=minor, colors="#9FB0CC", linewidths=0.4, alpha=0.38, extent=ext, origin="upper")
        ax.contour(big, levels=major, colors="#FFFFFF", linewidths=0.8, alpha=0.6, extent=ext, origin="upper")
    else:
        ax.contour(big, levels=minor, colors="#8FA6CC", linewidths=0.45, alpha=0.55, extent=ext, origin="upper")
        ax.contour(big, levels=major, colors="#FFFFFF", linewidths=0.9, alpha=0.75, extent=ext, origin="upper")
    ax.set_xlim(x0, x0 + wpx)
    ax.set_ylim(y0 + hpx, y0)
    fig.savefig(out, dpi=200, transparent=True)
    plt.close(fig)
    # 往標題（左側）平滑淡出
    im = np.asarray(Image.open(out).convert("RGBA").resize((W, H))).copy()
    g = np.clip((np.linspace(0, 1, W) - 0.42) / 0.34, 0, 1)
    g = g * g * (3 - 2 * g)
    im[..., 3] = (im[..., 3] * g[None, :]).astype(np.uint8)
    Image.fromarray(im).save(out, optimize=True)


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("outdir")
    ap.add_argument("--cache", default=os.path.join(tempfile.gettempdir(), "pxa_topo_tiles"))
    args = ap.parse_args()
    os.makedirs(args.outdir, exist_ok=True)
    dem = load_dem(args.cache)
    px, py, mpp = locate_peak(dem)
    print(f"peak pixel=({px}, {py})  elevation={dem[py, px]:.0f} m  {mpp:.1f} m/pixel")
    big = smooth(dem)
    render(big, px * UP, py * UP, mpp / UP, os.path.join(args.outdir, "topo_cover.png"), True)
    render(big, px * UP, py * UP, mpp / UP, os.path.join(args.outdir, "topo_chapter.png"), False)
    print("done")


if __name__ == "__main__":
    main()
