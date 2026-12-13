#!/usr/bin/env bash
# فحص: كل أداة شغالة ولا لأ. الأمر الوحيد اللي محتاج تفتكره بعد setup.sh
#   bash Scripts/check_install.sh
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
C="$ROOT/venvs/core/bin"
T="$ROOT/venvs/torch/bin"
W="$ROOT/venvs/whisper/bin"
fails=0
row() { printf '  %-18s %-7s %s\n' "$1" "$2" "$3"; }
have() { if eval "$2" >/dev/null 2>&1; then row "$1" "شغال" "$(eval "$3" 2>/dev/null | head -1)"; else row "$1" "ناقص" "$4"; fails=$((fails+1)); fi; }

echo
echo "أدوات النظام"
have "ffmpeg"        "command -v ffmpeg"        "ffmpeg -version | head -1 | cut -d' ' -f3" "شغّال setup.sh"
have "ffprobe"       "command -v ffprobe"       "ffprobe -version | head -1 | cut -d' ' -f3" "شغّال setup.sh"
have "google-chrome" "command -v google-chrome || command -v chromium || command -v chromium-browser" "google-chrome --version || chromium --version" "الكابشن العربي محتاجه"
have "node"          "command -v node"          "node --version" "مش ضروري غير لـ Motion Canvas"

echo
echo "الأدوات الخفيفة (venvs/core)"
have "edge-tts"        "[ -x $C/edge-tts ]"        "$C/edge-tts --version" "bash setup.sh core"
have "yt-dlp"          "[ -x $C/yt-dlp ]"          "$C/yt-dlp --version" "bash setup.sh core"
have "ffmpeg-normalize" "[ -x $C/ffmpeg-normalize ]" "$C/ffmpeg-normalize --version" "bash setup.sh core"
have "moviepy"         "$C/python -c 'import moviepy'" "$C/python -c 'import importlib.metadata as m;print(m.version(\"moviepy\"))'" "bash setup.sh core"
have "rembg"           "$C/python -c 'import rembg'"   "$C/python -c 'import rembg;print(\"2.0.69\")'" "bash setup.sh core"
have "arabic-reshaper" "$C/python -c 'import arabic_reshaper'" "echo 1.3" "bash setup.sh core"

echo
echo "الأدوات التقيلة (venvs/torch)"
have "torch"       "$T/python -c 'import torch'"       "$T/python -c 'import torch;print(torch.__version__)'" "bash setup.sh torch"
have "demucs"      "$T/python -c 'import demucs'"      "echo 'htdemucs'" "bash setup.sh torch"
have "deepfilternet" "$T/python -c 'import df'"        "echo '0.5.6'" "bash setup.sh torch"
have "realesrgan"  "$T/python -c 'import realesrgan'"  "echo 'x4plus'" "bash setup.sh torch"
have "gfpgan"      "$T/python -c 'import gfpgan'"      "echo 'v1.4'" "bash setup.sh torch"
have "bin/deepFilter" "[ -x $ROOT/bin/deepFilter ]"    "echo 'غلاف جاهز'" "bash setup.sh patches"

echo
echo "الصوت للنص (venvs/whisper)"
have "faster-whisper" "$W/python -c 'import faster_whisper'" "$W/python -c 'import faster_whisper;print(\"ok\")'" "bash setup.sh whisper"

echo
echo "الموديلات والخطوط"
have "RealESRGAN_x4plus" "[ -s $ROOT/models/RealESRGAN_x4plus.pth ]" "du -h $ROOT/models/RealESRGAN_x4plus.pth | cut -f1" "bash setup.sh models"
have "GFPGANv1.4"        "[ -s $ROOT/models/GFPGANv1.4.pth ]"        "du -h $ROOT/models/GFPGANv1.4.pth | cut -f1" "bash setup.sh models"
have "font: Cairo"        "[ -s $ROOT/fonts/Cairo.ttf ]"              "echo 'جاهز'" "bash setup.sh core"
have "rife"              "[ -d $ROOT/vendor/rife ]"                  "echo 'موجود'" "bash setup.sh rife"
have "motion-canvas"     "[ -d $ROOT/Video_Automation/motion_canvas/node_modules ]" "echo 'جاهز'" "bash setup.sh mc"

echo
if [ "$fails" -eq 0 ]; then
  echo "كله تمام. افتح WORKFLOWS.md وابدأ."
else
  echo "فيه $fails حاجة ناقصة. الأمر اللي جنبها بيجيبها."
fi
exit 0
