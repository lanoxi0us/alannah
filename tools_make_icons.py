"""Renders the Alannah monogram to the PNGs used by flutter_launcher_icons
and flutter_native_splash. Requires Pillow:  pip install pillow
Run from the project root:  python tools_make_icons.py"""
from PIL import Image, ImageDraw

S = 4  # supersample

def mono(size, fg, dot, bg=None, scale=1.0):
    n = size * S
    img = Image.new("RGBA", (n, n), bg or (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    k = n / 1024 * scale
    off = (n - 1024 * k) / 2
    p = lambda x, y: (off + x * k, off + y * k)
    d.polygon([p(512, 214), p(772, 810), p(690, 810), p(512, 392), p(334, 810), p(252, 810)], fill=fg)
    r = 46
    cx, cy = 512, 640
    d.ellipse([p(cx - r, cy - r), p(cx + r, cy + r)], fill=dot)
    return img.resize((size, size), Image.LANCZOS)

LIGHT, ORANGE, INK, DARKBG = "#F4F4F6", "#D96B43", "#1E1F22", "#121316"
mono(1024, LIGHT, ORANGE, DARKBG).convert("RGB").save("assets/icon/icon.png")
mono(1024, LIGHT, ORANGE).save("assets/icon/foreground.png")
mono(1024, "#FFFFFF", "#FFFFFF").save("assets/icon/monochrome.png")
# Splash: regular (xxxhdpi 384px) and Android 12 (1152px canvas, art in centre circle)
mono(384, LIGHT, ORANGE).save("assets/splash/monogram_dark.png")
mono(384, INK, ORANGE).save("assets/splash/monogram_light.png")
mono(1152, LIGHT, ORANGE, scale=0.62).save("assets/splash/monogram_dark_a12.png")
mono(1152, INK, ORANGE, scale=0.62).save("assets/splash/monogram_light_a12.png")
print("icons written")
