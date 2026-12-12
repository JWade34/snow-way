# Renders every SnowWay icon (web, Android, Play listing) from the iOS icon's own layers
# (mobile/ios/App/App/AppIcon.icon), so all platforms show the same cyan contour peak.
# Run from the repo root: python3 docs/store-assets/icon-2026-12/make_icons.py
# Needs rsvg-convert and magick (Homebrew librsvg and imagemagick).
import re, subprocess, os, tempfile

ROOT = os.getcwd()
LAYERS = "mobile/ios/App/App/AppIcon.icon/Assets"
CYAN, INK, SPLASH_BG = "#22D3EE", "#06090F", "#0F172A"
paths = [re.search(r'd="([^"]+)"', open(f"{LAYERS}/{n}.svg").read()).group(1) for n in ("outer", "inner", "summit")]
GLYPH = "".join(f'<path d="{d}"/>' for d in paths)
# The glyph spans x 150..874, y 270..800 in the 1024 canvas, the same place it sits in the iOS icon.

def glyph(scale=1.0):
    # Scale the glyph about the canvas center, keeping its iOS position relative to the center.
    t = 512 * (1 - scale)
    return f'<g fill="{INK}" transform="translate({t:.1f} {t:.1f}) scale({scale})">{GLYPH}</g>'

def svg(body):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">{body}</svg>'

ROUNDED = svg(f'<rect width="1024" height="1024" rx="225" fill="{CYAN}"/>' + glyph())    # app icon look, clear corners
SQUARE = svg(f'<rect width="1024" height="1024" fill="{CYAN}"/>' + glyph())               # the platform rounds it
MASKABLE = svg(f'<rect width="1024" height="1024" fill="{CYAN}"/>' + glyph(0.80))         # inside the 80% safe circle
ROUND = svg(f'<circle cx="512" cy="512" r="512" fill="{CYAN}"/>' + glyph(0.72))           # Android legacy round
FOREGROUND = svg(glyph(0.68))                                                             # adaptive: 66dp safe zone of 108dp
BACKGROUND = svg(f'<rect width="1024" height="1024" fill="{CYAN}"/>')

tmp = tempfile.mkdtemp()
def render(src, out, size):
    f = os.path.join(tmp, "in.svg"); open(f, "w").write(src)
    os.makedirs(os.path.dirname(out) or ".", exist_ok=True)
    subprocess.run(["rsvg-convert", "-w", str(size), "-h", str(size), f, "-o", out], check=True)

# Website
open("public/icon.svg", "w").write(ROUNDED + "\n")
render(ROUNDED, "public/icon.png", 512)
render(ROUNDED, "public/icons/icon-192.png", 192)
render(ROUNDED, "public/icons/icon-512.png", 512)
render(MASKABLE, "public/icons/maskable-512.png", 512)
render(SQUARE, "public/icons/apple-touch-icon.png", 180)
subprocess.run(["magick", "public/icons/apple-touch-icon.png", "-background", CYAN, "-alpha", "remove", "-alpha", "off", "public/icons/apple-touch-icon.png"], check=True)

# Google Play listing icon (512, full square, Play applies its own corner mask)
render(SQUARE, "docs/store-assets/play-icon-512.png", 512)

# Android launcher icons
RES = "mobile/android/app/src/main/res"
for d, k in {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}.items():
    render(ROUNDED, f"{RES}/mipmap-{d}/ic_launcher.png", int(48 * k))
    render(ROUND, f"{RES}/mipmap-{d}/ic_launcher_round.png", int(48 * k))
    render(FOREGROUND, f"{RES}/mipmap-{d}/ic_launcher_foreground.png", int(108 * k))
    render(BACKGROUND, f"{RES}/mipmap-{d}/ic_launcher_background.png", int(108 * k))

# Android splash screens: the rounded icon centered on the dark background, 28% of the short side
for dirpath, _, files in os.walk(RES):
    if "splash.png" in files and os.path.basename(dirpath).startswith("drawable"):
        out = os.path.join(dirpath, "splash.png")
        w, h = map(int, subprocess.run(["magick", "identify", "-format", "%w %h", out], capture_output=True, text=True, check=True).stdout.split())
        icon = os.path.join(tmp, "icon.png"); render(ROUNDED, icon, int(min(w, h) * 0.28))
        subprocess.run(["magick", "-size", f"{w}x{h}", f"xc:{SPLASH_BG}", icon, "-gravity", "center", "-composite",
                        "-alpha", "off", out], check=True)
print("done")
