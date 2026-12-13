#!/usr/bin/env python3
"""ريل 9:16 من صورة واحدة: حركة كاميرا، قطع لقطات، كابشن عربي، وموسيقى.

ده نفس الملف اللي طلّع ريل اللوك الكامل (olive-look-reel.mp4) يوم 13 ديسمبر 2026:
18 ثانية، 1080x1920، 30 فريم، H.264 + AAC، faststart.
التغيير الوحيد هنا إن مسارات الصورة والكابشن والموسيقى بقت بارامترات، والباقي زي ما هو.

    # 1) الكابشن (صور PNG من كروم)
    python3 Video_Automation/make_captions.py --lines examples/captions.txt --out work/cap
    # 2) الموسيقى
    python3 Audio/make_bed.py --out work/bed.wav --duration 18
    # 3) شوف لقطة من كل مشهد قبل الرندر
    python3 Video_Automation/make_reel.py --input examples/sample.jpg --preview work/preview.png
    # 4) الرندر
    python3 Video_Automation/make_reel.py --input examples/sample.jpg --out reel.mp4

5 مشاهد: لوك كامل، تفصيلة، تفصيلة تانية، كارت تفاصيل، ولوك كامل تاني يقفل على نفس الكادر
عشان الفيديو يلف على نفسه. الكابشن بيتحرك لفوق 10 بكسل وهو بيظهر.
لو صورتك مش flat-lay بنسبة 1023x1280، عدّل SHOTS و CARD_RECT تحت.
"""
import argparse
import os
import subprocess
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

# --- لو numpy أو Pillow مش موجودين في بايثون النظام، بنستخدم بيئة setup.sh لوحدنا ---
try:
    import numpy  # noqa: F401
    import PIL  # noqa: F401
except ImportError:
    import os as _os
    _venv = Path(__file__).resolve().parent.parent / "venvs" / "core" / "bin" / "python"
    if _venv.exists():
        _os.execv(str(_venv), [str(_venv), *sys.argv])
    raise SystemExit("محتاج numpy و Pillow. شغّل: bash setup.sh core")

_ap = argparse.ArgumentParser(description="ريل 9:16 من صورة واحدة")
_ap.add_argument("--input", required=True, help="الصورة المصدر")
_ap.add_argument("--out", default="work/reel.mp4", help="ملف الفيديو الناتج")
_ap.add_argument("--captions-dir", default="work/cap", help="مجلد cap1.png..cap5.png")
_ap.add_argument("--music", default="work/bed.wav", help="الموسيقى الخلفية")
_ap.add_argument("--preview", default=None, help="لقطة من كل مشهد في صورة واحدة، بدون رندر")
_ap.add_argument("--ffmpeg", default=os.environ.get("FFMPEG", "ffmpeg"))
_a = _ap.parse_args()

INPUT = _a.input
OUT = _a.out
CAP_DIR = Path(_a.captions_dir)
MUSIC = Path(_a.music)
PREVIEW = _a.preview
FFMPEG = _a.ffmpeg

if not Path(INPUT).is_file():
    sys.exit(f"مش لاقي الصورة: {INPUT}")
if not PREVIEW:
    if not Path(MUSIC).is_file():
        sys.exit(f"مش لاقي الموسيقى: {MUSIC}\nشغّل: python3 Audio/make_bed.py --out {MUSIC} --duration 18")
    for i in range(1, 6):
        if not (CAP_DIR / f"cap{i}.png").is_file():
            sys.exit(f"مش لاقي الكابشن: {CAP_DIR}/cap{i}.png\n"
                     f"شغّل: python3 Video_Automation/make_captions.py --lines examples/captions.txt --out {CAP_DIR}")


W,H = 1080,1920
FPS = 30
DUR = 18.0
NF  = int(DUR*FPS)
SRC = Image.open(INPUT).convert('RGB')
SW,SH = SRC.size                      # 1023x1280
UP = 2
BIG = SRC.resize((SW*UP, SH*UP), Image.LANCZOS)
BIG = BIG.filter(ImageFilter.UnsharpMask(radius=2.2, percent=70, threshold=2))

def smooth(p): 
    p=max(0.0,min(1.0,p)); return p*p*(3-2*p)

# ---------- background: blurred, darkened fill ----------
bh = H; bw = int(H*SW/SH)
bg = SRC.resize((bw,bh), Image.LANCZOS)
left = (bw - W)//2
bg = bg.crop((left,0,left+W,H))
bg = bg.filter(ImageFilter.GaussianBlur(52))
bg = ImageEnhance.Brightness(bg).enhance(0.52)
bg = ImageEnhance.Color(bg).enhance(0.85)
BG = bg.copy()

# ---------- generic rounded panel with soft shadow ----------
def rounded_block(im, radius=26, pad=64, shadow_alpha=150, shadow_off=14, blur=26):
    w,h = im.size
    mask = Image.new('L',(w,h),0)
    ImageDraw.Draw(mask).rounded_rectangle([0,0,w-1,h-1], radius=radius, fill=255)
    body = im.convert('RGBA').copy(); body.putalpha(mask)
    block = Image.new('RGBA',(w+2*pad, h+2*pad),(0,0,0,0))
    sh = Image.new('RGBA',(w,h),(0,0,0,shadow_alpha)); sh.putalpha(mask.point(lambda v:int(v*0.62)))
    block.paste(sh,(pad,pad+shadow_off),sh)
    block = block.filter(ImageFilter.GaussianBlur(blur))
    block.paste(body,(pad,pad),body)
    return block, pad

# ---------- full-look foreground (fitted, max zoom prebuilt) ----------
FIT_W = int(W*0.84); FIT_H = int(FIT_W*SH/SW)
FIT_MAX = SRC.resize((FIT_W,FIT_H), Image.LANCZOS)
FIT_MAX = FIT_MAX.filter(ImageFilter.UnsharpMask(radius=2.0, percent=60, threshold=2))
FIT_BLOCK, FIT_PAD = rounded_block(FIT_MAX, radius=28, pad=64, shadow_alpha=160, shadow_off=16, blur=30)

# ---------- shoes+watch detail card (prebuilt incl. shadow) ----------
CARD_RECT = (24, 958, 566, 1232)      # 542 x 274
card = SRC.crop(CARD_RECT)
CW = int(W*0.94); CH = int(CW*card.height/card.width)
card = card.resize((CW,CH), Image.LANCZOS)
card = card.filter(ImageFilter.UnsharpMask(radius=1.8, percent=65, threshold=2))
R = 26
mask = Image.new('L',(CW,CH),0)
ImageDraw.Draw(mask).rounded_rectangle([0,0,CW-1,CH-1], radius=R, fill=255)
card_rgba = card.convert('RGBA'); card_rgba.putalpha(mask)
PAD = 70
shadow = Image.new('RGBA',(CW+2*PAD, CH+2*PAD),(0,0,0,0))
sh = Image.new('RGBA',(CW,CH),(0,0,0,150))
sh.putalpha(mask.point(lambda v: int(v*0.62)))
shadow.paste(sh,(PAD,PAD+14),sh)
shadow = shadow.filter(ImageFilter.GaussianBlur(26))
CARD_BLOCK = Image.alpha_composite(shadow, Image.new('RGBA',shadow.size,(0,0,0,0)))
CARD_BLOCK.paste(card_rgba,(PAD,PAD),card_rgba)
CARD_W, CARD_H = CARD_BLOCK.size

# ---------- caption plates ----------
def cap_plate(i):
    im = Image.open(str(CAP_DIR / f'cap{i}.png')).convert('RGBA')
    return im
CAPS = {i:cap_plate(i) for i in range(1,6)}

# soft bottom scrim + vignette (prebuilt)
scrim = Image.new('L',(W,H),0)
d = ImageDraw.Draw(scrim)
for y in range(1150,H):
    a = int(255*0.42*((y-1150)/(H-1150))**1.2)
    d.line([(0,y),(W,y)], fill=a)
SC = Image.new('RGBA',(W,H),(0,0,0,0)); SC.putalpha(scrim)

vig = Image.new('L',(W,H),0)
dv = ImageDraw.Draw(vig)
for y in range(H):
    for x in range(0,W,8):
        pass
# cheap radial vignette via resized ellipse
vsmall = Image.new('L',(54,96),0)
dv2 = ImageDraw.Draw(vsmall)
dv2.ellipse([-6,-8,60,104], fill=255)
vig = vsmall.resize((W,H), Image.BILINEAR).filter(ImageFilter.GaussianBlur(60))
VIG = Image.new('RGBA',(W,H),(0,0,0,0))
VIG.putalpha(vig.point(lambda v: int((255-v)*0.34)))

# ---------- camera ----------
def cam_full(p, zin):
    z = (1.0 + 0.055*p) if zin else (1.055 - 0.055*p)
    w = int(FIT_W*z); h = int(FIT_H*z)
    im = FIT_MAX.resize((w,h), Image.BILINEAR)
    fr = BG.copy()
    fr.paste(im, ((W-w)//2, int((H-h)/2 - 6)))
    return fr

def cam_win(cx, cy, z0, z1, dx, dy, p):
    z = z0 + (z1-z0)*smooth(p)
    w = 720.0/z; h = 1280.0/z
    ccx = cx + dx*smooth(p); ccy = cy + dy*smooth(p)
    x0 = ccx - w/2; y0 = ccy - h/2
    x0 = max(0, min(SW-w, x0)); y0 = max(0, min(SH-h, y0))
    box = (int(x0*UP), int(y0*UP), int((x0+w)*UP), int((y0+h)*UP))
    return BIG.crop(box).resize((W,H), Image.LANCZOS)

def cam_card(p):
    z = 1.0 + 0.06*smooth(p)
    w = int(CARD_W*z); h = int(CARD_H*z)
    im = CARD_BLOCK.resize((w,h), Image.LANCZOS)
    fr = BG.copy()
    cy = int(860 - 16*smooth(p))
    fr.paste(im, ((W-w)//2, cy-h//2), im)
    return fr

SHOTS = [
    ('full',    0.0,  4.0, dict(zin=True)),
    ('win',     4.0,  7.4, dict(cx=380, cy=565, z0=1.34, z1=1.44, dx=6, dy=-26)),
    ('win',     7.4, 10.8, dict(cx=768, cy=540, z0=1.45, z1=1.35, dx=-6, dy=44)),
    ('card',   10.8, 14.2, dict()),
    ('full',   14.2, 18.0, dict(zin=False)),
]

def render_shot(si, t_abs):
    kind, s, e, kw = SHOTS[si]
    p = (t_abs - s)/(e - s)
    p = max(0.0, min(1.0, p))
    if kind=='full': return cam_full(p, kw['zin'])
    if kind=='card': return cam_card(p)
    return cam_win(p=p, **kw)

CAP_WIN = {1:(0.7,3.5), 2:(4.5,6.9), 3:(7.9,10.3), 4:(11.3,13.7), 5:(14.7,17.4)}
CAP_Y = 1470
FADE = 0.32

def add_caption(fr, t):
    rgba = fr.convert('RGBA')
    for i,(a,b) in CAP_WIN.items():
        if a-0.01 <= t <= b+0.01:
            k = 1.0
            if t < a+FADE: k = smooth((t-a)/FADE)
            elif t > b-FADE: k = smooth((b-t)/FADE)
            if k <= 0.002: continue
            pl = CAPS[i]
            if k < 1.0:
                al = pl.split()[3].point(lambda v: int(v*k))
                pl = pl.copy(); pl.putalpha(al)
            rise = int(10*(1-k))
            rgba.alpha_composite(pl, ((W-pl.width)//2, CAP_Y - pl.height//2 + rise))
    rgba.alpha_composite(SC); rgba.alpha_composite(VIG)
    return rgba.convert('RGB')

def frame(t):
    # crossfade between shots
    XF = 0.35
    for i in range(len(SHOTS)-1):
        b = SHOTS[i][2]
        if b-XF/2 <= t < b+XF/2:
            k = smooth((t-(b-XF/2))/XF)
            A = render_shot(i, min(t, SHOTS[i][2]-1e-4)).convert('RGB')
            B = render_shot(i+1, max(t, SHOTS[i+1][1])).convert('RGB')
            fr = Image.blend(A,B,k)
            return add_caption(fr, t)
    for i,(k,s,e,kw) in enumerate(SHOTS):
        if s <= t < e:
            return add_caption(render_shot(i,t), t)
    return add_caption(render_shot(len(SHOTS)-1, SHOTS[-1][2]-1e-4), t)

def render(out):
    cmd = [FFMPEG, '-y', '-hide_banner', '-loglevel', 'error',
           '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{W}x{H}', '-r', str(FPS), '-i', '-',
           '-i', str(MUSIC),
           '-c:v', 'libx264', '-preset', 'medium', '-crf', '19', '-pix_fmt', 'yuv420p',
           '-profile:v', 'high', '-level', '4.1', '-movflags', '+faststart',
           '-af', 'volume=-3dB', '-c:a', 'aac', '-b:a', '192k', '-ar', '48000', '-shortest', out]
    pr = subprocess.Popen(cmd, stdin=subprocess.PIPE)
    for n in range(NF):
        t = n / FPS
        pr.stdin.write(frame(t).tobytes())
        if n % 90 == 0:
            print(f'  فريم {n}/{NF}  t={t:.1f}s', flush=True)
    pr.stdin.close()
    pr.wait()
    return pr.returncode


if __name__ == '__main__':
    if PREVIEW:
        times = [1.6, 5.8, 9.2, 12.6, 16.4]
        sheet = Image.new('RGB', (len(times) * 216, 384), (0, 0, 0))
        for i, t in enumerate(times):
            sheet.paste(frame(t).resize((216, 384), Image.LANCZOS), (i * 216, 0))
        Path(PREVIEW).parent.mkdir(parents=True, exist_ok=True)
        sheet.save(PREVIEW)
        print('لقطة من المشاهد الخمسة:', PREVIEW)
    else:
        Path(OUT).parent.mkdir(parents=True, exist_ok=True)
        rc = render(OUT)
        print('تم:', OUT, '(rc', rc, ')')
        sys.exit(rc)
