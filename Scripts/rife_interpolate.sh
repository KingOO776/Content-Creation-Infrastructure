#!/usr/bin/env bash
# RIFE: تزويد فريمات فيديو (12 لـ 24 مثلاً).
#   bash Scripts/rife_interpolate.sh in.mp4 work/out24.mp4 24
#
# من التجربة: 480x270 من 12 لـ 24 فريم = 14 فريم في 8 ثواني على معالج واحد.
# على 1080p بطيء جداً بدون كارت شاشة.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
IN="${1:?محتاج ملف الإدخال}"; OUT="${2:?محتاج ملف الإخراج}"; FPS="${3:-24}"
D="$ROOT/vendor/rife"
[ -d "$D" ] || { echo "RIFE مش متسطب. شغّل: bash setup.sh rife" >&2; exit 1; }
[ -f "$ROOT/venvs/torch/bin/python" ] || { echo "torch مش متسطب. شغّل: bash setup.sh torch" >&2; exit 1; }
cd "$D"
PYTHONPATH="$D" "$ROOT/venvs/torch/bin/python" inference_video.py \
  --exp=1 --video="$IN" --output="$OUT" --fps="$FPS"
echo "تم: $OUT"
