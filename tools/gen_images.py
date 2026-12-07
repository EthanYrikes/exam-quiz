"""生成纸纹、应用图标与启动图资源。"""
import os, random, math
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
IMG = os.path.join(ROOT, 'assets', 'images')
os.makedirs(IMG, exist_ok=True)
SERIF = os.path.join(ROOT, 'assets', 'fonts', 'NotoSerifSC-SemiBold.ttf')

PAPER = (250, 246, 234)
INK = (38, 36, 32)
VERM = (169, 59, 47)
VERM_DARK = (142, 47, 37)

def paper_tile(size=512):
    random.seed(20260301)
    img = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    px = img.load()
    for y in range(size):
        for x in range(size):
            n = random.gauss(0, 3.2)
            a = max(0, min(18, int(abs(n) * 2.2)))
            px[x, y] = (90, 78, 58, a)
    d = ImageDraw.Draw(img)
    # 细纤维，跨边界回绕，保证可平铺
    for _ in range(70):
        x, y = random.randrange(size), random.randrange(size)
        ln = random.randint(8, 34)
        ang = random.uniform(-0.35, 0.35) + (math.pi if random.random() < 0.5 else 0)
        x2, y2 = x + math.cos(ang) * ln, y + math.sin(ang) * ln
        col = (120, 104, 76, random.randint(4, 9))
        d.line([(x, y), (x2, y2)], fill=col, width=1)
        if x2 < 0 or x2 >= size or y2 < 0 or y2 >= size:
            d.line([(x - size if x2 >= size else x + size, y), (x2 - size if x2 >= size else x2 + size, y2)], fill=col, width=1)
    img = img.filter(ImageFilter.GaussianBlur(0.35))
    img.save(os.path.join(IMG, 'paper_tile.png'), optimize=True)
    print('paper_tile.png', os.path.getsize(os.path.join(IMG, 'paper_tile.png')) // 1024, 'KB')

def seal(size, bg=PAPER, fg=VERM, text='及第', font_ratio=0.30, border=True, transparent=False):
    scale = 4
    S = size * scale
    img = Image.new('RGBA', (S, S), (0, 0, 0, 0) if transparent else bg + (255,))
    d = ImageDraw.Draw(img)
    pad = int(S * 0.10)
    if border:
        if transparent:
            # 实心朱砂印面：红底白字，边框用更深的朱砂压边
            d.rounded_rectangle(
                [pad, pad, S - pad, S - pad],
                radius=int(S * 0.035),
                fill=(fg[0], fg[1], fg[2], 255),
                outline=(max(0, fg[0] - 38), max(0, fg[1] - 28), max(0, fg[2] - 24), 255),
                width=max(2, int(S * 0.018)),
            )
        else:
            d.rounded_rectangle(
                [pad, pad, S - pad, S - pad],
                radius=int(S * 0.035),
                outline=(fg[0], fg[1], fg[2], 235),
                width=max(2, int(S * 0.018)),
            )
        p2 = pad + int(S * 0.028)
        inner = (255, 252, 244, 150) if transparent else (fg[0], fg[1], fg[2], 150)
        d.rounded_rectangle(
            [p2, p2, S - p2, S - p2],
            radius=int(S * 0.025),
            outline=inner,
            width=max(1, int(S * 0.006)),
        )
    fs = int(S * font_ratio)
    font = ImageFont.truetype(SERIF, fs)
    # 两字横排，字距收紧
    gap = -int(fs * 0.04)
    widths = [d.textlength(ch, font=font) for ch in text]
    total = sum(widths) + gap * (len(text) - 1)
    x = (S - total) / 2
    bbox = d.textbbox((0, 0), text, font=font)
    y = (S - (bbox[3] - bbox[1])) / 2 - bbox[1]
    for i, ch in enumerate(text):
        d.text((x, y), ch, font=font, fill=(255, 252, 244, 245))
        x += widths[i] + gap
    # 印泥质感：轻微缺口
    random.seed(77)
    for _ in range(int(S * 0.35)):
        px, py = random.randrange(pad, S - pad), random.randrange(pad, S - pad)
        if img.getpixel((px, py))[3] > 0:
            img.putpixel((px, py), (255, 255, 255, 0) if random.random() < 0.5 else (fg[0], fg[1], fg[2], random.randint(150, 240)))
    return img.resize((size, size), Image.LANCZOS)

def app_icon():
    S = 1024
    base = Image.new('RGB', (S, S), PAPER)
    # 细纸纹
    tile = Image.open(os.path.join(IMG, 'paper_tile.png')).resize((S, S))
    base = Image.alpha_composite(base.convert('RGBA'), tile)
    d = ImageDraw.Draw(base)
    # 外细线框
    d.rectangle([46, 46, S - 46, S - 46], outline=(38, 36, 32, 38), width=2)
    d.rectangle([58, 58, S - 58, S - 58], outline=(38, 36, 32, 20), width=1)
    s = seal(520, text='考', font_ratio=0.38, transparent=True)
    s = s.rotate(-3, resample=Image.BICUBIC, expand=True)
    base.alpha_composite(s, ((S - s.width) // 2, (S - s.height) // 2 - 8))
    base.convert('RGB').save(os.path.join(ROOT, 'assets', 'icon', 'icon_1024.png'), optimize=True)
    # 自适应图标前景：透明底 + 居中印章
    fg = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    s2 = seal(460, text='考', font_ratio=0.38, transparent=True).rotate(-3, resample=Image.BICUBIC, expand=True)
    fg.alpha_composite(s2, ((S - s2.width) // 2, (S - s2.height) // 2))
    fg.save(os.path.join(ROOT, 'assets', 'icon', 'icon_fg_1024.png'), optimize=True)

def mipmaps():
    src = Image.open(os.path.join(ROOT, 'assets', 'icon', 'icon_1024.png')).convert('RGBA')
    fg = Image.open(os.path.join(ROOT, 'assets', 'icon', 'icon_fg_1024.png')).convert('RGBA')
    res = os.path.join(ROOT, 'android', 'app', 'src', 'main', 'res')
    sizes = {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192}
    for dpi, s in sizes.items():
        d = os.path.join(res, f'mipmap-{dpi}')
        os.makedirs(d, exist_ok=True)
        src.resize((s, s), Image.LANCZOS).save(os.path.join(d, 'ic_launcher.png'))
        fg.resize((int(s * 1.5), int(s * 1.5)), Image.LANCZOS).save(os.path.join(d, 'ic_launcher_foreground.png'))
    # 自适应图标
    anydpi = os.path.join(res, 'mipmap-anydpi-v26')
    os.makedirs(anydpi, exist_ok=True)
    for name in ('ic_launcher.xml',):
        open(os.path.join(anydpi, name), 'w', encoding='utf-8').write('''<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
</adaptive-icon>
''')
    # 启动图 logo：从前景印章裁切居中
    b = fg.getbbox()
    if b:
        cropped = fg.crop(b)
        canvas = Image.new('RGBA', (1024, 1024), (0, 0, 0, 0))
        scale = min(760 / cropped.width, 760 / cropped.height)
        cropped = cropped.resize((int(cropped.width * scale), int(cropped.height * scale)), Image.LANCZOS)
        canvas.alpha_composite(cropped, ((1024 - cropped.width) // 2, (1024 - cropped.height) // 2))
        canvas.resize((260, 260), Image.LANCZOS).save(os.path.join(res, 'drawable', 'launch_logo.png'))
    vals = os.path.join(res, 'values')
    os.makedirs(vals, exist_ok=True)
    open(os.path.join(vals, 'colors.xml'), 'w', encoding='utf-8').write('''<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_background">#FAF6EA</color>
    <color name="paper">#FAF6EA</color>
</resources>
''')

if __name__ == '__main__':
    paper_tile()
    os.makedirs(os.path.join(ROOT, 'assets', 'icon'), exist_ok=True)
    app_icon()
    mipmaps()
    print('done')
