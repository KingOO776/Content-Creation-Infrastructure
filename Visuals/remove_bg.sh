#!/usr/bin/env bash
# شيل خلفية صورة (rembg).
#   bash Visuals/remove_bg.sh product.jpg work/product.png
#   bash Visuals/remove_bg.sh product.jpg work/product.png --model isnet-general-use
#
# الموديل الافتراضي u2net (حوالي 170 ميجا، بينزل أول مرة بس).
# للمنتجات isnet-general-use بيطلع حواف أنضف.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
IN="${1:?محتاج صورة الإدخال}"; OUT="${2:?محتاج مسار الإخراج}"
MODEL="u2net"
[ "${3:-}" = "--model" ] && MODEL="${4:?محتاج اسم الموديل}"
P="$ROOT/venvs/core/bin/python"
[ -x "$P" ] || { echo "rembg مش متسطب. شغّل: bash setup.sh core" >&2; exit 1; }
mkdir -p "$(dirname "$OUT")"
"$P" - "$IN" "$OUT" "$MODEL" <<'PYEOF'
import sys
from PIL import Image
from rembg import remove, new_session
src, out, model = sys.argv[1], sys.argv[2], sys.argv[3]
o = remove(Image.open(src), session=new_session(model))
o.save(out)
print(f"تم: {out}  {o.size[0]}x{o.size[1]}  موديل {model}")
PYEOF
