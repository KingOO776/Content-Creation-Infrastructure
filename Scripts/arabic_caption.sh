#!/usr/bin/env bash
# كابشن عربي كصورة PNG بخلفية شفافة، من كروم هيدلس.
# ليه؟ لأن ffmpeg drawtext بيكسر تشكيل العربي (آخر حرف بينقص أو الحروف بتتفصل).
#
#   bash Scripts/arabic_caption.sh "لوك كامل" work/cap.png
#   bash Scripts/arabic_caption.sh "متوفر الآن" work/cap.png 1080 78 "#ffffff"
#
# بيطلع صورة مقصوصة على قد الكلام بالظبط، جاهزة للـ overlay على الفيديو.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEXT="${1:?محتاج النص: bash Scripts/arabic_caption.sh \"النص\" out.png}"
OUT="${2:?محتاج مسار الصورة: out.png}"
W="${3:-1080}"; SIZE="${4:-78}"; COLOR="${5:-#ffffff}"

CHROME="$(command -v google-chrome || command -v chromium || command -v chromium-browser || true)"
[ -n "$CHROME" ] || { echo "محتاج جوجل كروم أو كروميوم. نزّله: sudo apt install chromium-browser" >&2; exit 1; }

PY="$ROOT/venvs/core/bin/python"
[ -x "$PY" ] || PY="python3"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
H=200
cat > "$TMP/cap.html" <<HTMLEOF
<!doctype html><html dir="rtl" lang="ar"><head><meta charset="utf-8"><style>
html,body{margin:0;padding:0;background:transparent;width:${W}px;height:${H}px;overflow:hidden}
#t{position:absolute;left:0;top:0;width:${W}px;height:${H}px;display:flex;align-items:center;justify-content:center;
   font-family:"Noto Sans Arabic","Noto Kufi Arabic","Noto Naskh Arabic",sans-serif;
   font-weight:700;font-size:${SIZE}px;line-height:1.35;letter-spacing:0;color:${COLOR};text-align:center;
   text-shadow:0 3px 10px rgba(0,0,0,.55), 0 10px 34px rgba(0,0,0,.45);}
</style></head><body><div id="t">${TEXT}</div></body></html>
HTMLEOF

"$CHROME" --headless=new --disable-gpu --no-sandbox --hide-scrollbars \
  --force-device-scale-factor=1 --window-size="${W},${H}" \
  --default-background-color=00000000 --screenshot="$TMP/full.png" \
  "file://$TMP/cap.html" >/dev/null 2>&1

"$PY" - "$TMP/full.png" "$OUT" <<'PYEOF'
import sys
from PIL import Image
src, out = sys.argv[1], sys.argv[2]
im = Image.open(src).convert("RGBA")
bb = im.getbbox()
if bb is None:
    sys.exit("الصورة طلعت فاضية: النص مش ظاهر. اتأكد إن فيه خط عربي متسطب")
im.crop(bb).save(out)
print(f"{out}  {im.crop(bb).size[0]}x{im.crop(bb).size[1]}")
PYEOF
