#!/usr/bin/env bash
# إصلاح لـ sk-video (اللي RIFE بيستعمله) مع numpy 1.24+:
# np.float و np.int اتشالوا من numpy. بنستبدلهم بـ float و int.
# الاستخدام: bash patches/skvideo_npfloat.sh venvs/torch
set -euo pipefail
VENV="${1:?محتاج مسار البيئة، مثال: venvs/torch}"
SP="$VENV/lib/python3.10/site-packages/skvideo"
[ -d "$SP" ] || SP="$(find "$VENV" -maxdepth 5 -type d -name skvideo 2>/dev/null | head -1)"
F="$SP/io/ffmpeg.py"
if [ ! -f "$F" ]; then
  echo "sk-video مش متسطب في $VENV، مفيش حاجة تتعمل"
  exit 0
fi
before=$(grep -c 'np\.float\b' "$F" || true)
sed -i 's/np\.float\b/float/g; s/np\.int\b/int/g' "$F"
after=$(grep -c 'np\.float\b' "$F" || true)
echo "sk-video: np.float كان $before مرة، بقى $after"
