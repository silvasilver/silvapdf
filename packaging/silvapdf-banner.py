"""Compose the SilvaPDF start-screen banner: the forest background, a dark scrim, the logo with a soft glow and
"Silva PDF" under it. Run from the repo root: python packaging/silvapdf-banner.py <background.png> <logo.png>"""
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

bg_path, logo_path = sys.argv[1], sys.argv[2]
W, H = 1920, 720
OUT = "assets/app-icon/silvapdf-banner.jpg"
FONT = "assets/fonts/Inter-SemiBold.ttf"

bg = Image.open(bg_path).convert("RGB")
# 8:3 strip through the middle of the 16:9 picture, scaled to the banner.
crop_h = bg.width * H // W
top = (bg.height - crop_h) // 2
bg = bg.crop((0, top, bg.width, top + crop_h)).resize((W, H), Image.Resampling.LANCZOS)

# Frosted left side: blend in a blurred copy where the logo sits, so the picture's on-screen text recedes.
mask = Image.linear_gradient("L").rotate(-90, expand=True).resize((W, H))  # 255 at the left, 0 at the right
mask = mask.point(lambda v: 255 if v > 150 else int(255 * (v / 150) ** 2.2))
bg = Image.composite(bg.filter(ImageFilter.GaussianBlur(22)), bg, mask).convert("RGBA")

# Scrim: darker on the left where the logo sits, fading out to the right.
scrim = Image.new("RGBA", (W, H))
d = ImageDraw.Draw(scrim)
for x in range(W):
    t = x / W
    a = int(170 * max(0.0, 1 - t / 0.68) ** 1.3) + 35
    d.line([(x, 0), (x, H)], fill=(4, 22, 32, min(a, 255)))
bg = Image.alpha_composite(bg, scrim)

logo = Image.open(logo_path).convert("RGBA")
side = 440
logo = logo.resize((side, side), Image.Resampling.LANCZOS)
cx, ly = 480, 70

# Glow: the logo's silhouette, blurred and tinted teal, behind it.
glow = Image.new("RGBA", (W, H))
sil = Image.new("RGBA", (side, side), (110, 220, 235, 0))
sil.putalpha(logo.getchannel("A").point(lambda a: int(a * 0.85)))
glow.paste(sil, (cx - side // 2, ly), sil)
glow = glow.filter(ImageFilter.GaussianBlur(38))
bg = Image.alpha_composite(bg, glow)
bg.alpha_composite(logo, (cx - side // 2, ly))

draw = ImageDraw.Draw(bg)
font = ImageFont.truetype(FONT, 104)
text = "Silva PDF"
tw = draw.textlength(text, font=font)
ty = ly + side + 34
# A soft shadow keeps the text legible over the bark highlights.
shadow = Image.new("RGBA", (W, H))
ImageDraw.Draw(shadow).text((cx - tw / 2, ty + 4), text, font=font, fill=(0, 0, 0, 200))
bg = Image.alpha_composite(bg, shadow.filter(ImageFilter.GaussianBlur(8)))
ImageDraw.Draw(bg).text((cx - tw / 2, ty), text, font=font, fill=(240, 246, 248, 255))

bg.convert("RGB").save(OUT, quality=88, optimize=True, progressive=False)
print(OUT, bg.size)
