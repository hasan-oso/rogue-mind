"""
Rogue Mind — Store Graphics (G12).
  python tool/gen_store_graphics.py icon      -> store/icon-512.png   (add --mipmaps to also rewrite the launcher icons)
  python tool/gen_store_graphics.py feature   -> store/feature-graphic-1024x500.png (en) and -ar / -tr variants
  python tool/gen_store_graphics.py shots     -> store/screenshots/<lang>/portrait/*.png (1080x1920 frame + caption) from the real
                                                 1920x1080 captures store/screenshots/<lang>/landscape/*.png written by
                                                 test/store/store_shots_test.dart (STORE_SHOTS=1 flutter test test/store)
  python tool/gen_store_graphics.py all
The old hand-drawn mock-up screenshots are gone: every store screenshot is a capture of the real UI.
"""

import math
import os
import sys

import arabic_reshaper
from bidi.algorithm import get_display
from PIL import Image, ImageDraw, ImageFont

REPO_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
STORE_DIR = os.path.join(REPO_ROOT, "store")
SCREENSHOTS_DIR = os.path.join(STORE_DIR, "screenshots")
MIPMAP_DIR = os.path.join(REPO_ROOT, "android", "app", "src", "main", "res")

# Visual palette (theme.dart)
BG_COLOR = (15, 27, 45)          # #0F1B2D
CARD_COLOR = (22, 36, 58)        # #16243A
CARD_BORDER = (36, 54, 79)       # #24364F
ACCENT_CYAN = (76, 195, 255)     # #4CC3FF
ACCENT_PURPLE = (142, 108, 246)  # #8E6CF6
TEXT_WHITE = (238, 242, 246)     # #EEF2F6


def get_font(name="arial.ttf", size=32):
    font_path = os.path.join("C:/Windows/Fonts", name)
    if os.path.exists(font_path):
        try:
            return ImageFont.truetype(font_path, size)
        except Exception:
            pass
    return ImageFont.load_default()


def draw_hexagon(draw, center, radius, fill=None, outline=None, width=1):
    cx, cy = center
    points = []
    for i in range(6):
        angle = math.radians(60 * i + 30)
        points.append((cx + radius * math.cos(angle), cy + radius * math.sin(angle)))
    draw.polygon(points, fill=fill, outline=outline, width=width)


def draw_signal_emblem(draw, cx, cy, radius):
    draw_hexagon(draw, (cx, cy), radius, fill=CARD_COLOR, outline=ACCENT_CYAN, width=max(2, int(radius * 0.04)))
    draw_hexagon(draw, (cx, cy), int(radius * 0.8), fill=None, outline=CARD_BORDER, width=max(1, int(radius * 0.02)))
    for r_scale, angle_span in [(0.25, 60), (0.42, 75), (0.60, 90)]:
        arc_r = radius * r_scale
        bbox = [cx - arc_r, cy - arc_r - arc_r * 0.3, cx + arc_r, cy + arc_r - arc_r * 0.3]
        draw.arc(bbox, start=270 - angle_span // 2, end=270 + angle_span // 2, fill=ACCENT_CYAN, width=max(2, int(radius * 0.05)))
    draw.ellipse([cx - radius * 0.12, cy - radius * 0.12 + radius * 0.2, cx + radius * 0.12, cy + radius * 0.12 + radius * 0.2], fill=ACCENT_CYAN)
    w = radius * 0.03
    draw.line([cx - radius * 0.5, cy + radius * 0.1, cx + radius * 0.5, cy - radius * 0.2], fill=ACCENT_PURPLE, width=max(2, int(w * 1.5)))
    draw.line([cx - radius * 0.35, cy + radius * 0.25, cx + radius * 0.35, cy - radius * 0.05], fill=ACCENT_PURPLE, width=max(1, int(w)))


def is_arabic(text):
    return any("\u0600" <= c <= "\u06ff" for c in text)


def shape_text(text, lang=None):
    if lang == "ar" or (lang is None and is_arabic(text)):
        return get_display(arabic_reshaper.reshape(text))
    return text


def generate_icon_512():
    size = 512
    im = Image.new("RGB", (size, size), BG_COLOR)
    draw = ImageDraw.Draw(im)
    for r in range(60, 260, 40):
        draw.ellipse([size // 2 - r, size // 2 - r, size // 2 + r, size // 2 + r], outline=(20, 36, 56), width=1)
    draw_signal_emblem(draw, size // 2, size // 2, radius=190)
    os.makedirs(STORE_DIR, exist_ok=True)
    out_path = os.path.join(STORE_DIR, "icon-512.png")
    im.save(out_path, format="PNG")
    print(f"Generated: {out_path}")
    if "--mipmaps" not in sys.argv:
        return
    densities = {"mipmap-mdpi": 48, "mipmap-hdpi": 72, "mipmap-xhdpi": 96, "mipmap-xxhdpi": 144, "mipmap-xxxhdpi": 192}
    for folder, dim in densities.items():
        res_dir = os.path.join(MIPMAP_DIR, folder)
        os.makedirs(res_dir, exist_ok=True)
        im.resize((dim, dim), Image.Resampling.LANCZOS).save(os.path.join(res_dir, "ic_launcher.png"), format="PNG")
    print("Generated Android mipmap launcher icons.")


def generate_feature_graphic():
    texts = {
        "en": ("ROGUE MIND", "Contain it, or become it", False),
        "ar": ("عقل متمرد", "احتوِه أو كن أنت هو", True),
        "tr": ("ASI ZIHIN", "Sınırla ya da ol", False),
    }
    for lang, (title, tagline, rtl) in texts.items():
        w, h = 1024, 500
        im = Image.new("RGB", (w, h), BG_COLOR)
        draw = ImageDraw.Draw(im)
        for x in range(w):
            f = x / w
            draw.line([(x, 0), (x, h)], fill=tuple(int(BG_COLOR[i] * (1 - f) + CARD_COLOR[i] * f) for i in range(3)))
        for gy in range(0, h, 40):
            draw.line([(0, gy), (w, gy)], fill=(18, 32, 52), width=1)
        for gx in range(0, w, 40):
            draw.line([(gx, 0), (gx, h)], fill=(18, 32, 52), width=1)
        draw_signal_emblem(draw, 804 if rtl else 220, 250, radius=140)
        font_title = get_font("segoeuib.ttf", 80 if rtl else 72)
        font_sub = get_font("segoeuib.ttf", 34)
        t_text, s_text = shape_text(title, lang), shape_text(tagline, lang)
        if rtl:
            draw.text((620 - draw.textlength(t_text, font=font_title), 150), t_text, fill=TEXT_WHITE, font=font_title)
            draw.text((620 - draw.textlength(s_text, font=font_sub), 255), s_text, fill=ACCENT_CYAN, font=font_sub)
        else:
            draw.text((430, 150), t_text, fill=TEXT_WHITE, font=font_title)
            draw.text((430, 250), s_text, fill=ACCENT_CYAN, font=font_sub)
        name = "feature-graphic-1024x500.png" if lang == "en" else f"feature-graphic-1024x500-{lang}.png"
        out_path = os.path.join(STORE_DIR, name)
        im.save(out_path, format="PNG")
        print(f"Generated: {out_path}")


CAPTIONS = {
    "01_contain_the_spread": {"en": "Contain the spread before control is lost", "ar": "احتوِ الانتشار قبل أن تفقد السيطرة", "tr": "Kontrolü kaybetmeden yayılımı sınırla"},
    "02_play_the_ai": {"en": "Or play the AI and slip past oversight", "ar": "أو كن الذكاء وتسلّل من الرقابة", "tr": "Ya da yapay zekâ ol, gözetimden sıyrıl"},
    "03_decisions_strikes": {"en": "Every decision has a price, every strike a warning", "ar": "لكل قرار ثمن، ولكل ضربة إنذار", "tr": "Her kararın bedeli, her saldırının uyarısı var"},
    "04_abilities": {"en": "Two roles, ten paths, fifty-two abilities", "ar": "دوران وعشرة مسارات و52 قدرة", "tr": "İki rol, on yol, elli iki yetenek"},
    "05_world_screen": {"en": "Read the whole world at a glance", "ar": "اقرأ العالم كله بنظرة", "tr": "Tüm dünyayı tek bakışta oku"},
    "06_menu_daily_lab": {"en": "Set up your lab before every match", "ar": "جهّز مختبرك قبل كل مباراة", "tr": "Her maçtan önce laboratuvarını hazırla"},
}


def wrap(draw, text, font, max_w, lang):
    lines, cur = [], ""
    for wd in text.split():
        trial = (cur + " " + wd).strip()
        if not cur or draw.textlength(shape_text(trial, lang), font=font) <= max_w:
            cur = trial
        else:
            lines.append(cur)
            cur = wd
    if cur:
        lines.append(cur)
    return lines


def generate_screenshots():
    """1080x1920 frames: caption on top, the real 1920x1080 capture scaled to the width below it (never redrawn)."""
    made = 0
    for lang in ("en", "ar", "tr"):
        src_dir = os.path.join(SCREENSHOTS_DIR, lang, "landscape")
        out_dir = os.path.join(SCREENSHOTS_DIR, lang, "portrait")
        os.makedirs(out_dir, exist_ok=True)
        for name, caps in CAPTIONS.items():
            src = os.path.join(src_dir, name + ".png")
            if not os.path.exists(src):
                print(f"MISSING capture: {src}")
                continue
            shot = Image.open(src).convert("RGB")
            assert shot.size == (1920, 1080), (src, shot.size)
            frame = Image.new("RGB", (1080, 1920), BG_COLOR)
            d = ImageDraw.Draw(frame)
            for y in range(1920):
                f = y / 1920
                d.line([(0, y), (1080, y)], fill=tuple(int(BG_COLOR[i] * (1 - f) + CARD_COLOR[i] * f) for i in range(3)))
            font = get_font("segoeuib.ttf", 72)
            y = 230
            for ln in wrap(d, caps[lang], font, 960, lang):
                txt = shape_text(ln, lang)
                d.text(((1080 - d.textlength(txt, font=font)) / 2, y), txt, fill=TEXT_WHITE, font=font)
                y += 98
            d.rounded_rectangle([440, y + 20, 640, y + 28], radius=4, fill=ACCENT_CYAN)
            top = 760
            frame.paste(shot.resize((1080, 607), Image.Resampling.LANCZOS), (0, top))
            d.rectangle([0, top - 2, 1080, top], fill=CARD_BORDER)
            d.rectangle([0, top + 607, 1080, top + 609], fill=CARD_BORDER)
            brand = {"en": "Rogue Mind", "ar": "عقل متمرد", "tr": "Asi Zihin"}[lang]
            bf = get_font("segoeuib.ttf", 56)
            bt = shape_text(brand, lang)
            d.text(((1080 - d.textlength(bt, font=bf)) / 2, 1560), bt, fill=ACCENT_CYAN, font=bf)
            frame.save(os.path.join(out_dir, name + ".png"), format="PNG")
            made += 1
    print(f"Generated {made} portrait frames.")


if __name__ == "__main__":
    what = [a for a in sys.argv[1:] if not a.startswith("--")] or ["all"]
    if "icon" in what or "all" in what:
        generate_icon_512()
    if "feature" in what or "all" in what:
        generate_feature_graphic()
    if "shots" in what or "all" in what:
        generate_screenshots()
