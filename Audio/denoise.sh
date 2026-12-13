#!/usr/bin/env bash
# شيل دوشة الخلفية (DeepFilterNet3).
#   bash Audio/denoise.sh noisy.wav work/clean.wav
#
# بيستخدم bin/deepFilter اللي setup.sh بيعمله، وهو اللي بيصلح مشكلة
# torchaudio.info/save في torchaudio 2.9+.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
IN="${1:?محتاج ملف الإدخال}"; OUT="${2:?محتاج ملف الإخراج}"
DF="$ROOT/bin/deepFilter"
[ -x "$DF" ] || { echo "bin/deepFilter مش موجود. شغّل: bash setup.sh torch && bash setup.sh patches" >&2; exit 1; }
mkdir -p "$(dirname "$OUT")"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
"$DF" "$IN" -o "$TMP" 2>&1 | tail -5
SRC="$(find "$TMP" -name '*_DeepFilterNet3.wav' -o -name '*.wav' | head -1)"
[ -n "$SRC" ] || { echo "DeepFilterNet مطلّعش ملف. شوف الرسالة فوق." >&2; exit 1; }
mv "$SRC" "$OUT"
echo "تم: $OUT"
