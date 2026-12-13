#!/usr/bin/env bash
# بيوريك بعينك ليه بنكتب العربي في كروم مش في ffmpeg drawtext.
#   bash Scripts/arabic_font_test.sh
# بيطلع work/font_test.png فيه 5 سطور: 4 خطوط بـ drawtext + سطر كروم.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
mkdir -p work
TXT="لوك كامل — لون الزيتون — جينز وحزام جلد"
printf '%s' "$TXT" > work/_ft.txt
FONTS_DIR=/usr/share/fonts/truetype/noto
LINES=()
i=0
try_dt() {
  local label="$1" font="$2"
  [ -f "$font" ] || { echo "  (مفيش $label)"; return; }
  i=$((i+1))
  ffmpeg -y -hide_banner -loglevel error -f lavfi -i "color=c=0x223344:s=1080x200" \
    -vf "drawtext=fontfile=$font:textfile=work/_ft.txt:fontsize=52:fontcolor=white:x=(w-text_w)/2:y=74" \
    -frames:v 1 "work/_ft_$i.png"
  LINES+=("work/_ft_$i.png")
  echo "  drawtext + $label"
}
echo "بجرّب drawtext مع:"
try_dt "Cairo (من مجلد fonts)"   "$ROOT/fonts/Cairo.ttf"
try_dt "Noto Naskh (من fonts)"   "$ROOT/fonts/NotoNaskhArabic.ttf"
try_dt "Noto Sans Arabic Bold"   "$FONTS_DIR/NotoSansArabic-Bold.ttf"
try_dt "Noto Kufi Arabic Bold"   "$FONTS_DIR/NotoKufiArabic-Bold.ttf"

CHROME="$(command -v google-chrome || command -v chromium || command -v chromium-browser || true)"
if [ -n "$CHROME" ]; then
  cat > work/_ft.html <<HTMLEOF
<!doctype html><html dir="rtl" lang="ar"><head><meta charset="utf-8"><style>
html,body{margin:0;background:#223344;width:1080px;height:200px}
#t{position:absolute;inset:0;display:flex;align-items:center;justify-content:center;
font-family:"Noto Sans Arabic","Noto Naskh Arabic",sans-serif;font-weight:700;font-size:52px;color:#fff}
</style></head><body><div id="t">${TXT}</div></body></html>
HTMLEOF
  "$CHROME" --headless=new --disable-gpu --no-sandbox --hide-scrollbars \
    --force-device-scale-factor=1 --window-size=1080,200 \
    --screenshot="$ROOT/work/_ft_chrome.png" "file://$ROOT/work/_ft.html" >/dev/null 2>&1
  LINES+=("work/_ft_chrome.png")
  echo "  كروم هيدلس (الطريقة الصح)"
fi

PY="$ROOT/venvs/core/bin/python"; [ -x "$PY" ] || PY="python3"
"$PY" - "${LINES[@]}" <<'PYEOF'
import sys
from PIL import Image
files = sys.argv[1:]
ims = [Image.open(f).convert("RGB") for f in files]
sheet = Image.new("RGB", (1080, 200 * len(ims)), (0, 0, 0))
for i, im in enumerate(ims):
    sheet.paste(im, (0, i * 200))
sheet.save("work/font_test.png")
print(f"\nاتحفظ في work/font_test.png ({len(ims)} سطر، من فوق لتحت بنفس الترتيب)")
PYEOF
