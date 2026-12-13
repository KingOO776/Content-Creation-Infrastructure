#!/usr/bin/env bash
# صوت بشري من نص، بأصوات مصرية (edge-tts).
#
#   bash Audio/tts.sh "أهلاً بيكم" work/voice.mp3
#   bash Audio/tts.sh --voice ar-EG-SalmaNeural --rate +10% "الكلام" work/voice.mp3
#   bash Audio/tts.sh --list
#
# أصوات مصرية: ar-EG-ShakirNeural (راجل)، ar-EG-SalmaNeural (ست)
# ملاحظة مهمة: الكود حر (LGPL) لكن خدمة مايكروسوفت اللي بتشتغل تحته شروطها في
# استخدام الصوت الناتج في إعلان مدفوع مش واضحة. شوف LICENSES.md قبل إعلان مدفوع.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
E="$ROOT/venvs/core/bin/edge-tts"
[ -x "$E" ] || { echo "edge-tts مش متسطب. شغّل: bash setup.sh core" >&2; exit 1; }

VOICE="ar-EG-ShakirNeural"; RATE=""; VOLUME=""; PITCH=""
while [ $# -gt 0 ]; do
  case "$1" in
    --list) "$E" --list-voices | grep -i -E "ar-EG|ar-SA" || "$E" --list-voices; exit 0 ;;
    --voice)  VOICE="$2"; shift 2 ;;
    --rate)   RATE="$2"; shift 2 ;;
    --volume) VOLUME="$2"; shift 2 ;;
    --pitch)  PITCH="$2"; shift 2 ;;
    -h|--help) sed -n '2,12p' "$0"; exit 0 ;;
    *) break ;;
  esac
done
TEXT="${1:?محتاج النص: bash Audio/tts.sh \"النص\" out.mp3}"
OUT="${2:?محتاج ملف الإخراج: out.mp3}"
mkdir -p "$(dirname "$OUT")"
ARGS=(--voice "$VOICE" --text "$TEXT" --write-media "$OUT")
[ -n "$RATE" ]   && ARGS+=(--rate "$RATE")
[ -n "$VOLUME" ] && ARGS+=(--volume "$VOLUME")
[ -n "$PITCH" ]  && ARGS+=(--pitch "$PITCH")
"$E" "${ARGS[@]}"
echo "تم: $OUT  ($(ffprobe -v error -show_entries format=duration -of csv=p=0 "$OUT" 2>/dev/null || echo '?') ثانية، صوت $VOICE)"
