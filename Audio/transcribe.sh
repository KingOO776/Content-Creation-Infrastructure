#!/usr/bin/env bash
# كلام لنص مع التوقيت (faster-whisper small, int8).
#
#   bash Audio/transcribe.sh work/voice.mp3
#   bash Audio/transcribe.sh work/voice.mp3 --srt work/voice.srt
#   bash Audio/transcribe.sh work/voice.mp3 --language en --model small
#
# من التجربة: 4 ثواني كلام عربي اتفرغوا في 2.7 ثانية على معالج واحد.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
P="$ROOT/venvs/whisper/bin/python"
[ -x "$P" ] || { echo "faster-whisper مش متسطب. شغّل: bash setup.sh whisper" >&2; exit 1; }
IN="${1:?محتاج ملف الصوت أو الفيديو}"; shift || true
LANG_ARG="ar"; MODEL="small"; SRT=""
while [ $# -gt 0 ]; do
  case "$1" in
    --srt) SRT="$2"; shift 2 ;;
    --language) LANG_ARG="$2"; shift 2 ;;
    --model) MODEL="$2"; shift 2 ;;
    *) echo "خيار مش معروف: $1" >&2; exit 1 ;;
  esac
done
"$P" - "$IN" "$LANG_ARG" "$MODEL" "$SRT" <<'PYEOF'
import sys, time
from faster_whisper import WhisperModel
src, lang, model_name, srt_path = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4]
t0 = time.time()
m = WhisperModel(model_name, device="cpu", compute_type="int8")
segs, info = m.transcribe(src, language=lang, beam_size=1)
segs = list(segs)
print(f"اللغة: {info.language} ({info.language_probability:.2f})، المدة {info.duration:.1f}s، استغرق {time.time()-t0:.1f}s\n")
for s in segs:
    print(f"[{s.start:6.2f} -> {s.end:6.2f}]  {s.text.strip()}")
if srt_path:
    def ts(x):
        h, r = divmod(x, 3600); m, s = divmod(r, 60)
        return f"{int(h):02d}:{int(m):02d}:{int(s):02d},{int((s%1)*1000):03d}"
    with open(srt_path, "w", encoding="utf-8") as f:
        for i, s in enumerate(segs, 1):
            f.write(f"{i}\n{ts(s.start)} --> {ts(s.end)}\n{s.text.strip()}\n\n")
    print(f"\nملف الترجمة: {srt_path}")
PYEOF
