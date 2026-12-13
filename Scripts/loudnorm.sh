#!/usr/bin/env bash
# موازنة مستوى الصوت (ffmpeg-normalize).
#   bash Scripts/loudnorm.sh in.wav out.wav            # peak -1 dB
#   bash Scripts/loudnorm.sh in.wav out.wav --lufs -14 # مستوى النشر على السوشيال
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
IN="${1:?محتاج ملف الإدخال}"; OUT="${2:?محتاج ملف الإخراج}"
MODE="peak"; TARGET="-1"
if [ "${3:-}" = "--lufs" ]; then MODE="ebur128"; TARGET="${4:?-محتاج رقم، مثال -14}"; fi
N="$ROOT/venvs/core/bin/ffmpeg-normalize"
[ -x "$N" ] || { echo "ffmpeg-normalize مش متسطب. شغّل: bash setup.sh core" >&2; exit 1; }
"$N" "$IN" -o "$OUT" -nt "$MODE" -t "$TARGET" -c:a pcm_s16le -f
echo "تم: $OUT  ($MODE $TARGET)"
