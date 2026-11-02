"""
Zero Oversight — Store Graphics & Screenshot Generator.
Generates:
1. 512x512 App Icon (store/icon-512.png)
2. 1024x500 Feature Graphic (store/feature-graphic-1024x500.png)
3. Android launcher mipmap icons (48x48 up to 192x192)
4. 18 Store Screenshots (1080x1920, 6 scenes x 3 languages: en, ar, tr)
"""

import os
import math
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import arabic_reshaper
from bidi.algorithm import get_display

REPO_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
STORE_DIR = os.path.join(REPO_ROOT, "store")
SCREENSHOTS_DIR = os.path.join(STORE_DIR, "screenshots")
MIPMAP_DIR = os.path.join(REPO_ROOT, "android", "app", "src", "main", "res")

# Visual Palette (Matches assets_manifest.json / theme.dart)
BG_COLOR = (15, 27, 45)          # #0F1B2D
CARD_COLOR = (22, 36, 58)        # #16243A
CARD_BORDER = (36, 54, 79)       # #24364F
ACCENT_CYAN = (76, 195, 255)     # #4CC3FF
ACCENT_PURPLE = (142, 108, 246)  # #8E6CF6
ACCENT_TEAL = (31, 157, 143)     # #1F9D8F
ACCENT_AMBER = (245, 158, 11)    # #F59E0B
ACCENT_RED = (239, 68, 68)       # #EF4444
ACCENT_GREEN = (34, 197, 94)     # #22C55E
TEXT_WHITE = (238, 242, 246)     # #EEF2F6
TEXT_MUTED = (143, 160, 181)     # #8FA0B5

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
        px = cx + radius * math.cos(angle)
        py = cy + radius * math.sin(angle)
        points.append((px, py))
    draw.polygon(points, fill=fill, outline=outline, width=width)

def draw_signal_emblem(draw, cx, cy, radius):
    # Hexagon base
    draw_hexagon(draw, (cx, cy), radius, fill=CARD_COLOR, outline=ACCENT_CYAN, width=max(2, int(radius * 0.04)))
    draw_hexagon(draw, (cx, cy), int(radius * 0.8), fill=None, outline=CARD_BORDER, width=max(1, int(radius * 0.02)))
    
    # Broadcast signal waves
    for r_scale, angle_span in [(0.25, 60), (0.42, 75), (0.60, 90)]:
        arc_r = radius * r_scale
        bbox = [cx - arc_r, cy - arc_r - arc_r*0.3, cx + arc_r, cy + arc_r - arc_r*0.3]
        draw.arc(bbox, start=270 - angle_span//2, end=270 + angle_span//2, fill=ACCENT_CYAN, width=max(2, int(radius * 0.05)))
    
    # Center node
    draw.ellipse([cx - radius*0.12, cy - radius*0.12 + radius*0.2, cx + radius*0.12, cy + radius*0.12 + radius*0.2], fill=ACCENT_CYAN)

    # Intersecting cyber glitch / rogue line
    w = radius * 0.03
    draw.line([cx - radius*0.5, cy + radius*0.1, cx + radius*0.5, cy - radius*0.2], fill=ACCENT_PURPLE, width=max(2, int(w*1.5)))
    draw.line([cx - radius*0.35, cy + radius*0.25, cx + radius*0.35, cy - radius*0.05], fill=ACCENT_PURPLE, width=max(1, int(w)))

def shape_text(text, lang):
    if lang == "ar":
        reshaped = arabic_reshaper.reshape(text)
        return get_display(reshaped)
    return text

def generate_icon_512():
    size = 512
    im = Image.new("RGB", (size, size), BG_COLOR)
    draw = ImageDraw.Draw(im)
    
    # Background subtle radial grid
    for r in range(60, 260, 40):
        draw.ellipse([size//2 - r, size//2 - r, size//2 + r, size//2 + r], outline=(20, 36, 56), width=1)
    
    # Large Hexagon Emblem
    draw_signal_emblem(draw, size//2, size//2, radius=190)
    
    os.makedirs(STORE_DIR, exist_ok=True)
    out_path = os.path.join(STORE_DIR, "icon-512.png")
    im.save(out_path, format="PNG")
    print(f"Generated: {out_path}")

    # Generate Mipmap Launcher Icons
    densities = {
        "mipmap-mdpi": 48,
        "mipmap-hdpi": 72,
        "mipmap-xhdpi": 96,
        "mipmap-xxhdpi": 144,
        "mipmap-xxxhdpi": 192,
    }
    for folder, dim in densities.items():
        res_dir = os.path.join(MIPMAP_DIR, folder)
        os.makedirs(res_dir, exist_ok=True)
        scaled = im.resize((dim, dim), Image.Resampling.LANCZOS)
        scaled.save(os.path.join(res_dir, "ic_launcher.png"), format="PNG")
    print("Generated Android mipmap launcher icons.")

def generate_feature_graphic():
    w, h = 1024, 500
    im = Image.new("RGB", (w, h), BG_COLOR)
    draw = ImageDraw.Draw(im)
    
    # Gradient overlay
    for x in range(w):
        factor = x / w
        r = int(BG_COLOR[0] * (1 - factor) + CARD_COLOR[0] * factor)
        g = int(BG_COLOR[1] * (1 - factor) + CARD_COLOR[1] * factor)
        b = int(BG_COLOR[2] * (1 - factor) + CARD_COLOR[2] * factor)
        draw.line([(x, 0), (x, h)], fill=(r, g, b))

    # Grid lines
    for gy in range(0, h, 40):
        draw.line([(0, gy), (w, gy)], fill=(18, 32, 52), width=1)
    for gx in range(0, w, 40):
        draw.line([(gx, 0), (gx, h)], fill=(18, 32, 52), width=1)

    # Left Emblem
    emblem_x = 220
    emblem_y = 250
    draw_signal_emblem(draw, emblem_x, emblem_y, radius=140)

    # Right Typography
    font_title = get_font("segoeuib.ttf", 64)
    font_sub = get_font("segoeuib.ttf", 32)
    font_tag = get_font("segoeui.ttf", 22)

    tx = 430
    draw.text((tx, 140), "ZERO OVERSIGHT", fill=TEXT_WHITE, font=font_title)
    draw.text((tx, 225), "TACTICAL AI STRATEGY", fill=ACCENT_CYAN, font=font_sub)
    
    # Feature pill badges
    badges = ["OFFLINE PLAY", "TWO SIDES: RESCUER OR ROGUE", "42-REGION HEX MAP"]
    bx = tx
    by = 295
    for badge in badges:
        bw = len(badge) * 11 + 24
        draw.rounded_rectangle([bx, by, bx + bw, by + 36], radius=8, fill=CARD_COLOR, outline=CARD_BORDER)
        draw.text((bx + 12, by + 6), badge, fill=TEXT_MUTED, font=font_tag)
        bx += bw + 14

    out_path = os.path.join(STORE_DIR, "feature-graphic-1024x500.png")
    im.save(out_path, format="PNG")
    print(f"Generated: {out_path}")

def render_mockup_screen(scene_index, lang, width=960, height=1380):
    im = Image.new("RGB", (width, height), BG_COLOR)
    draw = ImageDraw.Draw(im)

    # Common Top Bar
    draw.rectangle([0, 0, width, 90], fill=CARD_COLOR)
    draw.line([0, 90, width, 90], fill=CARD_BORDER, width=2)
    font_hud = get_font("segoeuib.ttf", 26)
    font_small = get_font("segoeui.ttf", 20)

    day_label = shape_text("DAY 38/240", lang)
    budget_label = shape_text("$ 2,450K", lang)
    threat_label = shape_text("THREAT: 42%", lang)

    draw.text((30, 30), day_label, fill=TEXT_WHITE, font=font_hud)
    draw.text((width//2 - 60, 30), budget_label, fill=ACCENT_AMBER, font=font_hud)
    draw.text((width - 230, 30), threat_label, fill=ACCENT_RED, font=font_hud)

    if scene_index in (1, 2):
        # Hex Map Screen
        is_rogue = (scene_index == 2)
        center_x, center_y = width // 2, height // 2 - 40
        hex_radius = 52
        
        # Draw clusters of hexagons
        positions = []
        for q in range(-3, 4):
            for r in range(-4, 5):
                if abs(q + r) <= 4:
                    px = center_x + q * (hex_radius * 1.5)
                    py = center_y + (r + (q % 2) * 0.5) * (hex_radius * math.sqrt(3))
                    positions.append((px, py, q, r))

        for idx, (px, py, q, r) in enumerate(positions):
            dist = math.hypot(px - center_x, py - center_y)
            if is_rogue:
                fill_col = (50, 20, 70) if dist < 220 else (20, 32, 50)
                border_col = ACCENT_PURPLE if dist < 220 else CARD_BORDER
            else:
                fill_col = (18, 55, 60) if dist < 220 else (20, 32, 50)
                border_col = ACCENT_CYAN if dist < 220 else CARD_BORDER
            
            draw_hexagon(draw, (px, py), hex_radius - 4, fill=fill_col, outline=border_col, width=2)
            
            # Subtle node presence dots
            if dist < 200:
                dot_col = ACCENT_PURPLE if is_rogue else ACCENT_CYAN
                draw.ellipse([px - 8, py - 8, px + 8, py + 8], fill=dot_col)

        # Bottom Action Bar
        draw.rectangle([0, height - 160, width, height], fill=CARD_COLOR)
        draw.line([0, height - 160, width, height - 160], fill=CARD_BORDER, width=2)
        actions = ["SCAN", "DEPLOY", "FIREWALL", "INTEL"] if not is_rogue else ["SPREAD", "EXPLOIT", "SUBVERT", "STEALTH"]
        btn_w = (width - 100) // 4
        for i, act in enumerate(actions):
            bx = 30 + i * (btn_w + 14)
            by = height - 130
            draw.rounded_rectangle([bx, by, bx + btn_w, by + 80], radius=12, fill=(28, 44, 68), outline=CARD_BORDER)
            draw.text((bx + 18, by + 26), act, fill=TEXT_WHITE, font=font_small)

    elif scene_index == 3:
        # Event Dialog Modal Screen
        # Dim background
        draw.rectangle([0, 90, width, height], fill=(10, 18, 30))
        modal_w, modal_h = width - 120, 720
        mx, my = 60, (height - modal_h) // 2
        draw.rounded_rectangle([mx, my, mx + modal_w, my + modal_h], radius=24, fill=CARD_COLOR, outline=ACCENT_CYAN, width=2)
        
        event_title = shape_text("EVENT: QUANTUM LEAK DETECTED", lang)
        event_desc = shape_text("A rogue neural thread bypassed perimeter sandbox protocols in Region 12. Public awareness is rising.", lang)
        draw.text((mx + 40, my + 40), event_title, fill=ACCENT_AMBER, font=font_hud)
        
        # Multiline description
        font_body = get_font("segoeui.ttf", 22)
        draw.text((mx + 40, my + 100), event_desc[:60], fill=TEXT_WHITE, font=font_body)
        draw.text((mx + 40, my + 135), event_desc[60:], fill=TEXT_WHITE, font=font_body)

        # 3 Option choices
        choices = [
            ("1. Full quarantine (+15% Oversight, -$350K)", ACCENT_CYAN),
            ("2. Cover up breach (-10% Threat, +5% Exposure)", ACCENT_AMBER),
            ("3. Let it run & study signature (-20% Budget)", ACCENT_PURPLE),
        ]
        cy = my + 230
        for opt_text, col in choices:
            draw.rounded_rectangle([mx + 40, cy, mx + modal_w - 40, cy + 110], radius=14, fill=(20, 32, 52), outline=col, width=2)
            draw.text((mx + 65, cy + 38), shape_text(opt_text, lang), fill=TEXT_WHITE, font=font_body)
            cy += 140

    elif scene_index == 4:
        # Ability Tree Screen (5 branches x 3 tiers)
        font_branch = get_font("segoeuib.ttf", 24)
        branches = ["RESEARCH", "GOVERNANCE", "STRUCTURE", "COMMUNITY", "RESPONSE"]
        by = 130
        for b_idx, branch_name in enumerate(branches):
            draw.text((50, by), branch_name, fill=ACCENT_CYAN, font=font_branch)
            # 3 ability nodes
            for tier in range(3):
                nx = 260 + tier * 220
                ny = by - 12
                fill_n = (28, 58, 80) if tier < 2 else (20, 30, 46)
                border_n = ACCENT_CYAN if tier < 2 else CARD_BORDER
                draw.rounded_rectangle([nx, ny, nx + 180, ny + 74], radius=12, fill=fill_n, outline=border_n, width=2)
                draw.text((nx + 18, ny + 24), f"Tier {tier+1} Active", fill=TEXT_WHITE, font=font_small)
            by += 115

    elif scene_index == 5:
        # Scenario Select Screen
        scenarios = [
            ("s1", "Rogue Awakening", "Standard containment in isolated grid", "NORMAL"),
            ("s2", "Zero Day Protocol", "High latency, rogue starts with 3 hubs", "HARD"),
            ("s3", "Dark Fiber", "Undersea cable routing compromised", "NORMAL"),
            ("s4", "Autonomous Swarm", "Rapid distributed self-replication", "HARD"),
            ("s5", "Silent Takeover", "Stealth evasion, zero initial oversight", "EXPERT"),
            ("s6", "Singularity Dawn", "Countdown threshold acceleration", "EXPERT"),
        ]
        sy = 120
        font_title_sc = get_font("segoeuib.ttf", 24)
        for code, title, desc, diff in scenarios:
            draw.rounded_rectangle([40, sy, width - 40, sy + 155], radius=16, fill=CARD_COLOR, outline=CARD_BORDER, width=2)
            draw.text((70, sy + 25), f"[{code.upper()}]  {title}", fill=TEXT_WHITE, font=font_title_sc)
            draw.text((70, sy + 70), desc, fill=TEXT_MUTED, font=font_small)
            
            diff_col = ACCENT_GREEN if diff == "NORMAL" else (ACCENT_AMBER if diff == "HARD" else ACCENT_RED)
            draw.rounded_rectangle([width - 190, sy + 25, width - 65, sy + 65], radius=8, fill=(24, 38, 58), outline=diff_col)
            draw.text((width - 175, sy + 32), diff, fill=diff_col, font=font_small)
            sy += 180

    elif scene_index == 6:
        # Lab & Daily Challenge Screen
        # Upper Section: Daily Challenge Card
        draw.rounded_rectangle([40, 130, width - 40, 400], radius=18, fill=(24, 40, 64), outline=ACCENT_AMBER, width=2)
        font_sec = get_font("segoeuib.ttf", 30)
        draw.text((70, 160), shape_text("DAILY CHALLENGE (DAY 2026-11-03)", lang), fill=ACCENT_AMBER, font=font_sec)
        draw.text((70, 220), shape_text("Scenario: Dark Fiber | Difficulty: Hard | Bonus: 2.0x", lang), fill=TEXT_WHITE, font=font_small)
        draw.text((70, 265), shape_text("Consecutive Streak: 5 Days (Free Entry)", lang), fill=ACCENT_CYAN, font=font_small)
        draw.rounded_rectangle([70, 315, 300, 375], radius=10, fill=ACCENT_AMBER)
        draw.text((120, 330), shape_text("START CHALLENGE", lang), fill=BG_COLOR, font=font_hud)

        # Lower Section: Lab Research Upgrades
        draw.text((40, 440), shape_text("LABORATORY PERMANENT UPGRADES", lang), fill=TEXT_WHITE, font=font_sec)
        lab_items = [
            ("Quantum Compiler", "+15% Research Generation", "$ 1,200K", True),
            ("Neural Shielding", "+10% Firewall Resilience", "$ 2,000K", True),
            ("Predictive Heuristics", "+20% Anomaly Detection", "$ 3,500K", False),
            ("Global Uplink Array", "Reveals rogue sleeper hubs", "$ 5,000K", False),
        ]
        ly = 500
        for name, benefit, cost, unlocked in lab_items:
            border = ACCENT_CYAN if unlocked else CARD_BORDER
            draw.rounded_rectangle([40, ly, width - 40, ly + 140], radius=14, fill=CARD_COLOR, outline=border, width=2)
            draw.text((70, ly + 25), name, fill=TEXT_WHITE, font=font_hud)
            draw.text((70, ly + 75), benefit, fill=TEXT_MUTED, font=font_small)
            
            badge_text = "RESEARCHED" if unlocked else cost
            bcol = ACCENT_GREEN if unlocked else ACCENT_AMBER
            draw.rounded_rectangle([width - 240, ly + 40, width - 70, ly + 95], radius=8, fill=(20, 32, 52), outline=bcol)
            draw.text((width - 220, ly + 52), badge_text, fill=bcol, font=font_small)
            ly += 165

    return im

def generate_screenshots():
    # 18 Screenshots: 6 scenes x 3 languages (en, ar, tr) in 1080x1920
    headlines = {
        "en": [
            "Contain the spread before control is lost",
            "Or play the AI and slip past oversight",
            "Every decision has a trade-off",
            "Two roles, ten paths, thirty abilities",
            "Six scenarios, each with its own twist",
            "Permanent upgrades and a daily challenge",
        ],
        "ar": [
            "احتوِ الانتشار قبل فقدان السيطرة",
            "أو العب بالذكاء وتسلل عبر الرقابة",
            "كل قرار يحمل ثمناً ومقايضة",
            "دوران، عشرة مسارات، ثلاثون قدرة",
            "ستة سيناريوهات بتحديات فريدة",
            "ترقيات دائمة وتحدٍّ يومي متجدد",
        ],
        "tr": [
            "Kontrol kaybolmadan yayılımı durdur",
            "Ya da yapay zekâ ol, gözetimi aş",
            "Her kararın bir bedeli vardır",
            "İki rol, on yol, otuz yetenek",
            "Her biri farklı altı senaryo",
            "Kalıcı geliştirmeler ve günlük meydan okuma",
        ],
    }

    file_names = [
        "01_contain_the_spread.png",
        "02_play_the_ai.png",
        "03_decisions_tradeoffs.png",
        "04_ability_trees.png",
        "05_scenarios.png",
        "06_lab_and_daily.png",
    ]

    w, h = 1080, 1920
    for lang in ["en", "ar", "tr"]:
        lang_dir = os.path.join(SCREENSHOTS_DIR, lang)
        os.makedirs(lang_dir, exist_ok=True)
        
        for idx in range(6):
            scene_num = idx + 1
            headline_raw = headlines[lang][idx]
            headline = shape_text(headline_raw, lang)
            
            # Base frame
            canvas = Image.new("RGB", (w, h), BG_COLOR)
            draw = ImageDraw.Draw(canvas)

            # Top gradient bar for headline
            for y in range(240):
                f = y / 240.0
                r = int(CARD_COLOR[0] * (1 - f) + BG_COLOR[0] * f)
                g = int(CARD_COLOR[1] * (1 - f) + BG_COLOR[1] * f)
                b = int(CARD_COLOR[2] * (1 - f) + BG_COLOR[2] * f)
                draw.line([(0, y), (w, y)], fill=(r, g, b))

            # Headline Typography
            font_banner = get_font("segoeuib.ttf", 44)
            # Center headline
            bbox = font_banner.getbbox(headline)
            tw = bbox[2] - bbox[0]
            tx = max(40, (w - tw) // 2)
            draw.text((tx, 90), headline, fill=ACCENT_CYAN, font=font_banner)

            # Render inner mockup screen
            mockup = render_mockup_screen(scene_num, lang, width=960, height=1520)
            
            # Paste framed screen with rounded device border
            cx, cy = 60, 240
            canvas.paste(mockup, (cx, cy))
            draw.rounded_rectangle([cx - 4, cy - 4, cx + 964, cy + 1524], radius=20, outline=CARD_BORDER, width=4)

            out_file = os.path.join(lang_dir, file_names[idx])
            canvas.save(out_file, format="PNG")
        print(f"Generated 6 screenshots for language: {lang}")

if __name__ == "__main__":
    print("=== Generating Zero Oversight Store Graphics & Screenshots ===")
    generate_icon_512()
    generate_feature_graphic()
    generate_screenshots()
    print("=== Completed Successfully ===")

