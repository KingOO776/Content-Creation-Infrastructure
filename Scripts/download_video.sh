#!/usr/bin/env bash
# تحميل فيديو بـ yt-dlp.
#   bash Scripts/download_video.sh "https://example.com/clip.mp4" work/
#
# تحذير من التجربة: يوتيوب من IP السيرفر بيقف على
# "Sign in to confirm you're not a bot". روابط الميديا المباشرة بتنزل عادي.
# لو محتاج يوتيوب: نزّل على جهازك وارفع الملف.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
URL="${1:?محتاج الرابط}"
OUTDIR="${2:-$ROOT/work}"
mkdir -p "$OUTDIR"
Y="$ROOT/venvs/core/bin/yt-dlp"
[ -x "$Y" ] || { echo "yt-dlp مش متسطب. شغّل: bash setup.sh core" >&2; exit 1; }
"$Y" --no-playlist -f "bv*+ba/b" --merge-output-format mp4 \
     -o "$OUTDIR/%(title).80s.%(ext)s" "$URL" 2>&1 | tail -20
echo "اتحفظ في: $OUTDIR"
