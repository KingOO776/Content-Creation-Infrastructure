#!/usr/bin/env bash
# تكبير صورة بجودة (Real-ESRGAN x4plus).
#   bash Visuals/upscale.sh small.png work/big.png       # 4x
#   bash Visuals/upscale.sh small.png work/big2x.png 2   # 2x
#
# من التجربة: 256x256 بقت 1024x1024 في 19.7 ثانية على معالج واحد بدون كارت شاشة.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
IN="${1:?محتاج صورة الإدخال}"; OUT="${2:?محتاج مسار الإخراج}"; SCALE="${3:-4}"
P="$ROOT/venvs/torch/bin/python"
M="$ROOT/models/RealESRGAN_x4plus.pth"
[ -x "$P" ] || { echo "torch مش متسطب. شغّل: bash setup.sh torch" >&2; exit 1; }
[ -s "$M" ] || { echo "الموديل مش موجود. شغّل: bash setup.sh models" >&2; exit 1; }
mkdir -p "$(dirname "$OUT")"
"$P" - "$IN" "$OUT" "$SCALE" "$M" <<'PYEOF'
import sys
import numpy as np
import torch
from PIL import Image
from basicsr.archs.rrdbnet_arch import RRDBNet
from realesrgan import RealESRGANer

src, out, scale, weights = sys.argv[1], sys.argv[2], float(sys.argv[3]), sys.argv[4]
model = RRDBNet(num_in_ch=3, num_out_ch=3, num_feat=64, num_block=23, num_grow_ch=32, scale=4)
up = RealESRGANer(scale=4, model_path=weights, model=model, tile=0, tile_pad=10,
                  pre_pad=0, half=False, device=torch.device("cpu"))
im = Image.open(src).convert("RGB")
res, _ = up.enhance(np.array(im), outscale=scale)
Image.fromarray(res).save(out)
print(f"تم: {out}  {im.size[0]}x{im.size[1]} -> {res.shape[1]}x{res.shape[0]}")
PYEOF
