#!/usr/bin/env python3
"""قص السكوت من فيديو أو صوت (بديل auto-editor اللي مش شغال عندنا).

auto-editor محتاج glibc 2.38 والجهاز عليه 2.35، فبنستخدم silencedetect من ffmpeg
وبنقطع بفلتر select في مرور واحد.

    python3 Scripts/cut_silence.py in.mp4 out.mp4
    python3 Scripts/cut_silence.py in.mp4 out.mp4 --threshold -30dB --min-silence 0.5
    python3 Scripts/cut_silence.py in.mp4 out.mp4 --dry-run     # يعرض المقاطع بس

بيقطع بضمانة صغيرة (0.12 ثانية) على كل ناحية عشان الكلام ما يتقصّش.
اتجرب يوم 13 ديسمبر 2026 على ffmpeg 8.1.3.
"""
import argparse
import json
import re
import subprocess
import sys


def run(cmd):
    return subprocess.run(cmd, capture_output=True, text=True)


def probe_duration(path):
    p = run(["ffprobe", "-v", "error", "-show_entries", "format=duration",
             "-of", "default=nw=1:nk=1", path])
    try:
        return float(p.stdout.strip())
    except ValueError:
        sys.exit(f"مش عارف أقرا طول الملف: {path}\n{p.stderr[-400:]}")


def detect_silence(path, threshold, min_silence):
    p = run(["ffmpeg", "-hide_banner", "-nostats", "-i", path,
             "-af", f"silencedetect=noise={threshold}:d={min_silence}",
             "-f", "null", "-"])
    starts = [float(x) for x in re.findall(r"silence_start:\s*(-?[\d.]+)", p.stderr)]
    ends = [float(x) for x in re.findall(r"silence_end:\s*([\d.]+)", p.stderr)]
    return starts, ends


def keep_intervals(total, starts, ends, pad):
    """السكوت [s,e] بيتشال، واللي فاضل هو اللي بنحتفظ بيه، مع pad ضمانة."""
    sil = []
    for i, s in enumerate(starts):
        e = ends[i] if i < len(ends) else total
        sil.append((max(0.0, s + pad), min(total, e - pad)))
    keep, cursor = [], 0.0
    for s, e in sil:
        if s > cursor + 0.05:
            keep.append((cursor, s))
        cursor = max(cursor, e)
    if cursor < total - 0.05:
        keep.append((cursor, total))
    return keep


def main():
    ap = argparse.ArgumentParser(description="قص السكوت بـ ffmpeg silencedetect")
    ap.add_argument("input")
    ap.add_argument("output")
    ap.add_argument("--threshold", default="-35dB", help="مستوى الصوت اللي بيتحسب سكوت (افتراضي -35dB)")
    ap.add_argument("--min-silence", default="0.4", help="أقل مدة سكوت بالثواني (افتراضي 0.4)")
    ap.add_argument("--pad", type=float, default=0.12, help="ضمانة حوالين الكلام بالثواني (افتراضي 0.12)")
    ap.add_argument("--crf", type=int, default=20)
    ap.add_argument("--dry-run", action="store_true", help="يعرض المقاطع بدون ما يكتب ملف")
    args = ap.parse_args()

    total = probe_duration(args.input)
    starts, ends = detect_silence(args.input, args.threshold, args.min_silence)
    keep = keep_intervals(total, starts, ends, args.pad)
    if not keep:
        sys.exit("كله طلع سكوت، مفيش حاجة تتحفظ. جرّب --threshold أوطى")

    kept = sum(e - s for s, e in keep)
    print(f"الطول الأصلي {total:.2f}s، هيفضل {kept:.2f}s، اتشال {total - kept:.2f}s سكوت")
    print(json.dumps([[round(s, 2), round(e, 2)] for s, e in keep], ensure_ascii=False))
    if args.dry_run:
        return

    expr = "+".join(f"between(t,{s:.3f},{e:.3f})" for s, e in keep)
    cmd = ["ffmpeg", "-y", "-hide_banner", "-loglevel", "error", "-i", args.input,
           "-vf", f"select='{expr}',setpts=N/FRAME_RATE/TB",
           "-af", f"aselect='{expr}',asetpts=N/SR/TB",
           "-c:v", "libx264", "-crf", str(args.crf), "-preset", "veryfast",
           "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "192k",
           "-movflags", "+faststart", args.output]
    p = run(cmd)
    if p.returncode != 0:
        sys.exit("ffmpeg فشل:\n" + p.stderr[-1500:])
    print(f"تم: {args.output}")


if __name__ == "__main__":
    main()
