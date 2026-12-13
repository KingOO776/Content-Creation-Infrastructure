#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# Content-Creation-Infrastructure - تثبيت كل حاجة من الصفر
#
#   bash setup.sh            كل حاجة
#   bash setup.sh core       الأدوات الخفيفة بس (أسرع بكتير)
#   bash setup.sh torch      torch + أدوات الصور والصوت
#   bash setup.sh whisper    تحويل الكلام لنص
#   bash setup.sh rife       موديل RIFE
#   bash setup.sh mc         Motion Canvas
#   bash setup.sh models     موديلات Real-ESRGAN و GFPGAN
#   bash setup.sh patches    إصلاحات المكتبات بس
#   bash setup.sh check      فحص اللي متسطب
#
# كل حاجة بتتحط جوه المجلد ده. مفيش sudo ومفيش تغيير في النظام.
# ---------------------------------------------------------------------------
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"

PY="${PYTHON:-python3}"
VENV_CORE="$ROOT/venvs/core"
VENV_TORCH="$ROOT/venvs/torch"
VENV_WHISPER="$ROOT/venvs/whisper"
BIN="$ROOT/bin"
MODELS="$ROOT/models"
FONTS="$ROOT/fonts"
VENDOR="$ROOT/vendor"
TORCH_INDEX="https://download.pytorch.org/whl/cpu"
TORCH_PIN="torch==2.14.1 torchvision==0.29.2 torchaudio==2.11.1"

say()  { printf '\n\033[1;36m==> %s\033[0m\n' "$*"; }
ok()   { printf '    \033[32m[ok]\033[0m %s\n' "$*"; }
warn() { printf '    \033[33m[!]\033[0m %s\n' "$*"; }
die()  { printf '\033[31m[x] %s\033[0m\n' "$*" >&2; exit 1; }

mkdir -p "$BIN" "$MODELS" "$FONTS" "$VENDOR" "$ROOT/work" "$ROOT/venvs"

# ---------------------------------------------------------------------------
system_check() {
  say "فحص النظام"
  command -v "$PY" >/dev/null 2>&1 || die "مش لاقي python3. نزّله الأول: sudo apt install python3 python3-venv"
  "$PY" - <<'PY' || die "محتاج بايثون 3.10 أو أحدث"
import sys
sys.exit(0 if sys.version_info >= (3, 10) else 1)
PY
  ok "python: $("$PY" --version 2>&1)"
  if "$PY" -m venv --help >/dev/null 2>&1; then ok "venv متاح"; else die "محتاج python3-venv: sudo apt install python3-venv"; fi
  if command -v node >/dev/null 2>&1; then
    ok "node: $(node --version) / npm $(npm --version 2>/dev/null || echo '?')"
  else
    warn "مفيش node، وMotion Canvas مش هيشتغل. نزّله من nodejs.org (من 18 وطالع)"
  fi
  ok "المكان: $ROOT"
}

# ---------------------------------------------------------------------------
ensure_ffmpeg() {
  say "ffmpeg"
  if command -v ffmpeg >/dev/null 2>&1 && command -v ffprobe >/dev/null 2>&1; then
    ok "$(ffmpeg -version | head -1)"
    return
  fi
  if [ -x "$BIN/ffmpeg" ] && [ -x "$BIN/ffprobe" ]; then
    ok "ffmpeg موجود في bin/"
    export PATH="$BIN:$PATH"
    return
  fi
  warn "مفيش ffmpeg، بننزّل نسخة جاهزة (حوالي 40 ميجا)"
  local url="https://johnvansickle.com/ffmpeg/releases/ffmpeg-release-amd64-static.tar.xz"
  local tmp="$ROOT/work/ffmpeg-static.tar.xz"
  curl -fL --retry 3 -o "$tmp" "$url" || die "تنزيل ffmpeg فشل. نزّله بإيدك: sudo apt install ffmpeg"
  tar -xf "$tmp" -C "$ROOT/work"
  local dir
  dir="$(find "$ROOT/work" -maxdepth 1 -type d -name 'ffmpeg-*-static' | head -1)"
  [ -n "$dir" ] || die "فك الضغط فشل"
  cp "$dir/ffmpeg" "$dir/ffprobe" "$BIN/"
  chmod +x "$BIN/ffmpeg" "$BIN/ffprobe"
  rm -rf "$tmp" "$dir"
  export PATH="$BIN:$PATH"
  ok "$("$BIN/ffmpeg" -version | head -1)"
}

# ---------------------------------------------------------------------------
ensure_fonts() {
  say "الخطوط"
  local base="https://raw.githubusercontent.com/google/fonts/main/ofl"
  if [ ! -s "$FONTS/Cairo.ttf" ]; then
    curl -fL --retry 3 -o "$FONTS/Cairo.ttf" "$base/cairo/Cairo%5Bslnt%2Cwght%5D.ttf" \
      && ok "Cairo.ttf" || warn "تنزيل Cairo فشل، الكابشن هيستخدم خط النظام"
  else ok "Cairo.ttf"; fi
  if [ ! -s "$FONTS/NotoNaskhArabic.ttf" ]; then
    curl -fL --retry 3 -o "$FONTS/NotoNaskhArabic.ttf" "$base/notonaskharabic/NotoNaskhArabic%5Bwght%5D.ttf" \
      && ok "NotoNaskhArabic.ttf" || warn "تنزيل Noto Naskh فشل"
  else ok "NotoNaskhArabic.ttf"; fi
  if command -v fc-list >/dev/null 2>&1 && fc-list :lang=ar 2>/dev/null | grep -q .; then
    ok "خط عربي متسطب على النظام (كروم هيلاقيه)"
  else
    warn "مفيش خط عربي على النظام، كروم ممكن يطلع مربعات. نزّل: sudo apt install fonts-noto-core fonts-noto-naskh-arabic"
  fi
}

# ---------------------------------------------------------------------------
make_venv() {
  local v="$1"
  if [ -x "$v/bin/python" ]; then ok "البيئة موجودة: ${v#$ROOT/}"; else
    "$PY" -m venv "$v" || die "إنشاء البيئة فشل: $v"
    ok "عملت بيئة: ${v#$ROOT/}"
  fi
  "$v/bin/pip" install -q --upgrade pip wheel >/dev/null 2>&1 || warn "تحديث pip فشل، بنكمل"
}

install_core() {
  say "الأدوات الخفيفة (صوت، تحميل، تجميع)"
  make_venv "$VENV_CORE"
  "$VENV_CORE/bin/pip" install --no-cache-dir -r "$ROOT/requirements/core.txt" \
    || die "تثبيت الأدوات الخفيفة فشل. جرب تاني، أو شوف الرسالة فوق"
  ok "$("$VENV_CORE/bin/edge-tts" --version 2>/dev/null || echo 'edge-tts')"
  ok "yt-dlp $("$VENV_CORE/bin/yt-dlp" --version 2>/dev/null || echo '?')"
}

install_torch() {
  say "torch والأدوات التقيلة (الصور والصوت بالذكاء الاصطناعي)"
  make_venv "$VENV_TORCH"
  warn "الجزء ده بينزّل حوالي 1.5 جيجا، خد وقتك"
  "$VENV_TORCH/bin/pip" install --no-cache-dir --index-url "$TORCH_INDEX" $TORCH_PIN \
    || die "تثبيت torch فشل"
  ok "$("$VENV_TORCH/bin/python" -c 'import torch,torchvision;print("torch",torch.__version__,"torchvision",torchvision.__version__)')"
  # deepfilternet بيطلب numpy<2 فبينزل نسخة قديمة، و realesrgan بعد كده بيرجع numpy 2.
  # التحذير اللي بيطلع في النص ده متوقع ومش بيمنع الشغل.
  "$VENV_TORCH/bin/pip" install --no-cache-dir -r "$ROOT/requirements/torch.txt" \
    || die "تثبيت أدوات torch فشل"
  ok "demucs / deepfilternet / realesrgan / gfpgan اتسطبوا"
}

install_whisper() {
  say "faster-whisper (كلام لنص)"
  make_venv "$VENV_WHISPER"
  "$VENV_WHISPER/bin/pip" install --no-cache-dir -r "$ROOT/requirements/whisper.txt" || die "تثبيت faster-whisper فشل"
  ok "faster-whisper جاهز (الموديل بينزل أول مرة تستخدمه)"
}

install_mc() {
  say "Motion Canvas"
  if ! command -v npm >/dev/null 2>&1; then warn "مفيش npm، تخطينا Motion Canvas"; return; fi
  ( cd "$ROOT/Video_Automation/motion_canvas" && npm install --no-audit --no-fund ) \
    || die "npm install فشل"
  ok "node_modules جاهزة"
}

install_models() {
  say "موديلات Real-ESRGAN و GFPGAN"
  if [ ! -s "$MODELS/RealESRGAN_x4plus.pth" ]; then
    curl -fL --retry 3 -o "$MODELS/RealESRGAN_x4plus.pth" \
      "https://github.com/xinntao/Real-ESRGAN/releases/download/v0.1.0/RealESRGAN_x4plus.pth" \
      && ok "RealESRGAN_x4plus.pth" || warn "تنزيل موديل Real-ESRGAN فشل"
  else ok "RealESRGAN_x4plus.pth"; fi
  if [ ! -s "$MODELS/GFPGANv1.4.pth" ]; then
    curl -fL --retry 3 -o "$MODELS/GFPGANv1.4.pth" \
      "https://github.com/TencentARC/GFPGAN/releases/download/v1.3.4/GFPGANv1.4.pth" \
      && ok "GFPGANv1.4.pth" || warn "تنزيل موديل GFPGAN فشل"
  else ok "GFPGANv1.4.pth"; fi
}

install_rife() {
  say "RIFE (تزويد الفريمات)"
  [ -x "$VENV_TORCH/bin/python" ] || die "سطب torch الأول: bash setup.sh torch"
  local d="$VENDOR/rife"
  if [ ! -d "$d/.git" ]; then
    mkdir -p "$VENDOR"
    git clone --depth 1 https://github.com/hzwer/ECCV2022-RIFE.git "$d" || die "كلون RIFE فشل"
    ok "RIFE اتحمّل"
  else ok "RIFE موجود"; fi
  if [ ! -f "$d/train_log/flownet.pkl" ] && [ -z "$(find "$d" -maxdepth 2 -name 'flownet.pkl' 2>/dev/null)" ]; then
    "$VENV_TORCH/bin/pip" install -q --no-cache-dir gdown >/dev/null 2>&1 || true
    ( cd "$d" && "$VENV_TORCH/bin/gdown" 1APIzVeI-4ZZCEuIRE1m6WYfSCaOsi_7_ -O rife_hd.zip && unzip -o -q rife_hd.zip -d . && rm -f rife_hd.zip ) \
      || warn "تنزيل موديل RIFE فشل"
    ok "موديل RIFE"
  else ok "موديل RIFE موجود"; fi
  "$VENV_TORCH/bin/pip" install -q --no-cache-dir sk-video >/dev/null 2>&1 || warn "sk-video فشل"
  bash "$ROOT/patches/skvideo_npfloat.sh" "$VENV_TORCH" || warn "إصلاح sk-video محتاج مراجعة"
}

apply_patches() {
  say "الإصلاحات (patches)"
  [ -x "$VENV_TORCH/bin/python" ] || { warn "مفيش بيئة torch، تخطينا الإصلاحات"; return; }

  # 1) torchaudio/backend/common.py: DeepFilterNet بيدوّر على AudioMetaData هنا
  local sp
  sp="$("$VENV_TORCH/bin/python" -c 'import sysconfig;print(sysconfig.get_paths()["purelib"])')"
  mkdir -p "$sp/torchaudio/backend"
  cat > "$sp/torchaudio/backend/common.py" <<'PYEOF'
from dataclasses import dataclass


@dataclass
class AudioMetaData:
    sample_rate: int = 0
    num_frames: int = 0
    num_channels: int = 0
    bits_per_sample: int = 0
    encoding: str = ""
PYEOF
  ok "torchaudio/backend/common.py"

  # 2) غلاف deepFilter + shim لـ torchaudio.info/save
  cat > "$BIN/deepFilter" <<EOF
#!$VENV_TORCH/bin/python
import sys
sys.path.insert(0, "$ROOT/patches")
import df_compat  # noqa: F401  بيصلح torchaudio قبل ما df يتحمل
from df.enhance import run
sys.argv[0] = "deepFilter"
run()
EOF
  chmod +x "$BIN/deepFilter"
  if "$VENV_TORCH/bin/python" -c "import df" >/dev/null 2>&1; then ok "bin/deepFilter جاهز"; else warn "DeepFilterNet مش متسطب، الغلاف مش هيعمل حاجة"; fi

  # 3) basicsr + torchvision 0.29
  local tvdir
  tvdir="$("$VENV_TORCH/bin/python" -c 'import torchvision,os;print(os.path.dirname(torchvision.__file__))' 2>/dev/null || true)"
  if [ -n "$tvdir" ] && [ -d "$tvdir/transforms" ]; then
    cp "$ROOT/patches/basicsr_functional_tensor.py" "$tvdir/transforms/functional_tensor.py"
    ok "torchvision/transforms/functional_tensor.py"
  else
    warn "مش لاقي torchvision، تخطينا إصلاح basicsr"
  fi

  # 4) sk-video np.float
  bash "$ROOT/patches/skvideo_npfloat.sh" "$VENV_TORCH" >/dev/null 2>&1 || true
}

# ---------------------------------------------------------------------------
check_all() {
  bash "$ROOT/Scripts/check_install.sh" || true
}

summary() {
  say "خلصنا"
  cat <<EOF
    شوف اللي شغال:      bash Scripts/check_install.sh
    أول خطوة جاهزة:     افتح WORKFLOWS.md
    تجربة سريعة للريل:  python3 Video_Automation/make_reel.py --input examples/sample.jpg --preview work/preview.png

    الأدوات بتتنده من البيئات اللي جوه venvs/:
      venvs/core/bin/...      edge-tts, yt-dlp, ffmpeg-normalize, rembg
      venvs/torch/bin/...     realesrgan, gfpgan, demucs
      venvs/whisper/bin/...   faster-whisper
    والسكربتات في Scripts/ و Audio/ و Visuals/ بتعرف تروح لوحدها.
EOF
}

# ---------------------------------------------------------------------------
main() {
  local what="${1:-all}"
  case "$what" in
    all)
      system_check; ensure_ffmpeg; ensure_fonts
      install_core; install_torch; install_whisper
      install_models; apply_patches; install_mc; install_rife
      check_all; summary ;;
    core)    system_check; ensure_ffmpeg; ensure_fonts; install_core; check_all ;;
    torch)   system_check; install_torch; install_models; apply_patches ;;
    whisper) install_whisper ;;
    mc)      install_mc ;;
    models)  install_models ;;
    rife)    install_rife ;;
    patches) apply_patches ;;
    check)   check_all ;;
    -h|--help|help) sed -n '2,20p' "$0" ;;
    *) die "مش فاهم الأمر: $what. جرّب: bash setup.sh [core|torch|whisper|rife|mc|models|patches|check]" ;;
  esac
}

main "$@"
