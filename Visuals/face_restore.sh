#!/usr/bin/env bash
# إصلاح الوشوش في صورة (GFPGAN v1.4).
#   bash Visuals/face_restore.sh old.jpg work/face.png
#   bash Visuals/face_restore.sh old.jpg work/face.png 2   # تكبير 2x
#
# بيشتغل على الوش بس، مش بيصلح الصورة كلها. من التجربة: وش 128px طلع في 8 ثواني.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
IN="${1:?محتاج صورة الإدخال}"; OUT="${2:?محتاج مسار الإخراج}"; UP="${3:-2}"
P="$ROOT/venvs/torch/bin/python"
M="$ROOT/models/GFPGANv1.4.pth"
[ -x "$P" ] || { echo "torch مش متسطب. شغّل: bash setup.sh torch" >&2; exit 1; }
[ -s "$M" ] || { echo "الموديل مش موجود. شغّل: bash setup.sh models" >&2; exit 1; }
mkdir -p "$(dirname "$OUT")"
"$P" - "$IN" "$OUT" "$UP" "$M" <<'PYEOF'
import sys
import cv2
import torch
from gfpgan import GFPGANer

src, out, up, weights = sys.argv[1], sys.argv[2], int(sys.argv[3]), sys.argv[4]
rest = GFPGANer(model_path=weights, upscale=up, arch="clean", channel_multiplier=2,
                bg_upsampler=None, device=torch.device("cpu"))
img = cv2.imread(src)
if img is None:
    sys.exit(f"مش عارف أفتح الصورة: {src}")
_, _, res = rest.enhance(img, has_aligned=False, only_center_face=False, paste_back=True)
if res is None:
    sys.exit("مفيش وش اتلقى في الصورة")
cv2.imwrite(out, res)
print(f"تم: {out}  {res.shape[1]}x{res.shape[0]}")
PYEOF
