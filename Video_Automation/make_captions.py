#!/usr/bin/env python3
"""كابشن عربي كصور PNG بخلفية شفافة، بيتكتب في كروم هيدلس.

ليه كروم ومش ffmpeg drawtext؟
لأن drawtext على النسخة اللي عندنا بيكسر تشكيل العربي: جرّبنا 4 خطوط، واحد طلّع
الحروف مقطوعة وآخر حرف ناقص، وواحد طلّع مربعات، والشرطة الطويلة بقت مربع في
خطين. كروم بيطلّع العربي صح في كل الحالات. شوف Scripts/arabic_font_test.sh.

    python3 Video_Automation/make_captions.py --lines examples/captions.txt --out work/cap
    python3 Video_Automation/make_captions.py --text "لوك كامل" --text "متوفر الآن" --out work/cap

المخرجات: work/cap/cap1.png, cap2.png, ... مقصوصة على قد الكلام بالظبط.
اتجرب يوم 13 ديسمبر 2026 وطلع كابشن ريل اللوك الكامل.
"""
import argparse
import html
import os
import shutil
import subprocess
import sys
import tempfile

HTML = """<!doctype html><html dir="rtl" lang="ar"><head><meta charset="utf-8">
<style>
  html,body{{margin:0;padding:0;background:transparent;width:{w}px;height:{h}px;overflow:hidden}}
  #t{{position:absolute;left:0;top:0;width:{w}px;height:{h}px;display:flex;
     align-items:center;justify-content:center;
     font-family:"Noto Sans Arabic","Noto Kufi Arabic","Noto Naskh Arabic",sans-serif;
     font-weight:700;font-size:{size}px;line-height:1.35;letter-spacing:0;
     color:{color};text-align:center;
     text-shadow:0 3px 10px rgba(0,0,0,.55), 0 10px 34px rgba(0,0,0,.45);}}
</style></head><body><div id="t">{text}</div></body></html>"""


def find_chrome():
    for name in ("google-chrome", "google-chrome-stable", "chromium", "chromium-browser"):
        p = shutil.which(name)
        if p:
            return p
    sys.exit("محتاج جوجل كروم أو كروميوم. نزّله: sudo apt install chromium-browser")


def main():
    ap = argparse.ArgumentParser(description="كابشن عربي PNG من كروم هيدلس")
    ap.add_argument("--lines", help="ملف فيه سطر لكل كابشن")
    ap.add_argument("--text", action="append", default=[], help="كابشن مباشرة (تتكرر)")
    ap.add_argument("--out", default="work/cap", help="مجلد المخرجات (افتراضي work/cap)")
    ap.add_argument("--width", type=int, default=1080)
    ap.add_argument("--height", type=int, default=1920)
    ap.add_argument("--size", type=int, default=78, help="حجم الخط للسطر القصير")
    ap.add_argument("--small-size", type=int, default=70, help="حجم الخط للسطر الطويل")
    ap.add_argument("--short-chars", type=int, default=12, help="تحت كام حرف يعتبر السطر قصير")
    ap.add_argument("--color", default="#ffffff")
    args = ap.parse_args()

    lines = list(args.text)
    if args.lines:
        with open(args.lines, encoding="utf-8") as f:
            lines += [l.strip() for l in f if l.strip()]
    if not lines:
        sys.exit("مفيش كلام. استخدم --lines ملف أو --text \"النص\"")

    try:
        from PIL import Image
    except ImportError:
        venv = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                            "venvs", "core", "bin", "python")
        if os.path.exists(venv):
            os.execv(venv, [venv] + sys.argv)
        sys.exit("محتاج Pillow. شغّل: bash setup.sh core")

    chrome = find_chrome()
    os.makedirs(args.out, exist_ok=True)
    tmp = tempfile.mkdtemp()
    try:
        for i, text in enumerate(lines, start=1):
            size = args.size if len(text) <= args.short_chars else args.small_size
            page = os.path.join(tmp, f"cap{i}.html")
            with open(page, "w", encoding="utf-8") as f:
                f.write(HTML.format(w=args.width, h=args.height, size=size,
                                     color=args.color, text=html.escape(text)))
            shot = os.path.join(tmp, f"cap{i}_full.png")
            subprocess.run([chrome, "--headless=new", "--disable-gpu", "--no-sandbox",
                            "--hide-scrollbars", "--force-device-scale-factor=1",
                            f"--window-size={args.width},{args.height}",
                            "--default-background-color=00000000",
                            f"--screenshot={shot}", f"file://{page}"],
                           check=True, capture_output=True)
            im = Image.open(shot).convert("RGBA")
            bb = im.getbbox()
            if bb is None:
                sys.exit(f"الكابشن {i} طلع فاضي، غالباً مفيش خط عربي متسطب")
            crop = im.crop(bb)
            out = os.path.join(args.out, f"cap{i}.png")
            crop.save(out)
            print(f"cap{i}.png  {crop.size[0]}x{crop.size[1]}  {text}")
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    print(f"\n{len(lines)} كابشن في {args.out}/")


if __name__ == "__main__":
    main()
