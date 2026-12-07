"""构建「及第」App 的字体子集与题库资源。

用法: python tools/build_assets.py
- 从 Windows 字体目录读取 Noto Serif SC / Noto Sans SC 可变字体（OFL）
- 实例化 400/500/600 字重
- 按 GB2312 + 题库 + lib/ 内所有中文字符做子集，控制 APK 体积
- 复制清洗后的题库到 assets/books/xi_gai_lun.json
"""
import json, os, re, sys, glob
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont
from fontTools import subset

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'assets', 'fonts')
ASSETS = os.path.join(ROOT, 'assets')
os.makedirs(OUT, exist_ok=True)
os.makedirs(ASSETS, exist_ok=True)

SERIF_SRC = r'C:\Windows\Fonts\NotoSerifSC-VF.ttf'
SANS_SRC = r'C:\Windows\Fonts\NotoSansSC-VF.ttf'

def gb2312_chars():
    chars = set()
    for b1 in range(0xB0, 0xF8):
        for b2 in range(0xA1, 0xFF):
            try:
                chars.add(bytes([b1, b2]).decode('gb2312'))
            except Exception:
                pass
    return chars

def source_chars():
    chars = set()
    # 题库（按书目）
    book_files = sorted(glob.glob(os.path.join(ROOT, 'assets', 'books', '*.json')))
    for qpath in book_files:
        chars |= set(open(qpath, encoding='utf-8').read())
    if not book_files:
        qpath = os.path.join(os.path.dirname(ROOT), '刷题App', '题库源', 'questions.clean.json')
        if os.path.exists(qpath):
            chars |= set(open(qpath, encoding='utf-8').read())
    # Dart 源码里的中文
    for p in glob.glob(os.path.join(ROOT, 'lib', '**', '*.dart'), recursive=True):
        chars |= set(open(p, encoding='utf-8').read())
    # 常见中文标点、符号、拉丁
    extra = '　、。，；：！？…—·《》〈〉「」『』【】（）〔〕“”‘’～＋－×÷＝％＃＆＊／＼｜＠＄＾＆＿＋－×√✓✗≤≥±※→←↑↓●○■□◆◇★☆△▲▽▼℃'
    chars |= set(extra)
    chars |= set(chr(i) for i in range(0x20, 0x7F))
    return {c for c in chars if c.strip() or c == ' '}

def build(src, weight, family, out_name, chars):
    font = TTFont(src)
    inst = instantiateVariableFont(font, {'wght': weight}, updateFontNames=True)
    # 子集
    opts = subset.Options()
    opts.layout_features = ['*']
    opts.name_IDs = ['*']
    opts.name_legacy = True
    opts.notdef_outline = True
    opts.recalc_bounds = True
    opts.drop_tables += ['DSIG']
    sub = subset.Subsetter(options=opts)
    sub.populate(text=''.join(sorted(chars)))
    sub.subset(inst)
    # 统一字体家族名，便于 Flutter 配置
    name = inst['name']
    for rec in list(name.names):
        try:
            s = rec.toUnicode()
        except Exception:
            continue
        if rec.nameID in (1, 16):
            rec.string = family
        elif rec.nameID in (4,):
            rec.string = f'{family} {weight}'
        elif rec.nameID in (6,):
            rec.string = f'{family}-{weight}'
        elif rec.nameID in (2, 17):
            rec.string = 'Regular' if weight == 400 else ('Medium' if weight == 500 else 'SemiBold')
    path = os.path.join(OUT, out_name)
    inst.save(path)
    print(f'{out_name}: {os.path.getsize(path)/1048576:.2f} MB')
    return path

def main():
    chars = gb2312_chars() | source_chars()
    # 加入常用 UI 文案兜底
    chars |= set('及第题库练习模考错题收藏统计设置首页单选多选判断正确错误答案解析教材页码继续开始交卷成绩回顾学习记录每日目标搜索关于版本免责声明离线重置数据震动字号标准大')
    print('charset:', len(chars))
    build(SERIF_SRC, 400, 'NotoSerifSC', 'NotoSerifSC-Regular.ttf', chars)
    build(SERIF_SRC, 600, 'NotoSerifSC', 'NotoSerifSC-SemiBold.ttf', chars)
    build(SANS_SRC, 400, 'NotoSansSC', 'NotoSansSC-Regular.ttf', chars)
    build(SANS_SRC, 500, 'NotoSansSC', 'NotoSansSC-Medium.ttf', chars)

    # 题库资源
    clean = os.path.join(os.path.dirname(ROOT), '刷题App', '题库源', 'questions.clean.json')
    fallback = os.path.join(os.path.dirname(ROOT), '刷题App', 'questions.json')
    src = clean if os.path.exists(clean) else fallback
    if os.path.exists(src):
        data = json.load(open(src, encoding='utf-8'))
        out_dir = os.path.join(ASSETS, 'books')
        os.makedirs(out_dir, exist_ok=True)
        json.dump(data, open(os.path.join(out_dir, 'xi_gai_lun.json'), 'w', encoding='utf-8'),
                  ensure_ascii=False, indent=1)
        print('assets/books/xi_gai_lun.json ->', len(data), 'from', src)
    else:
        print('WARNING: no questions json found', file=sys.stderr)

if __name__ == '__main__':
    main()
