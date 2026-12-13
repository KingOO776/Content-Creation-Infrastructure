"""إصلاح لـ DeepFilterNet 0.5.6 مع torchaudio 2.9 وأحدث.

DeepFilterNet بينده torchaudio.info و torchaudio.load و torchaudio.save،
والتلاتة اتشالوا من torchaudio من نسخة 2.9. الملف ده بيرجعهم بـ soundfile.

بيتحمّل قبل df عشان يشتغل: الغلاف bin/deepFilter بيعمل import df_compat الأول.
اتجرب يوم 12 ديسمبر 2026 على torchaudio 2.11.1.
"""
import soundfile as sf
import torch
import torchaudio

try:
    from torchaudio.backend.common import AudioMetaData
except Exception:  # torchaudio جديد مش فيه الموديول ده أصلاً
    from dataclasses import dataclass

    @dataclass
    class AudioMetaData:  # noqa: D101
        sample_rate: int = 0
        num_frames: int = 0
        num_channels: int = 0
        bits_per_sample: int = 0
        encoding: str = ""


def _info(filepath, **kw):
    i = sf.info(str(filepath))
    return AudioMetaData(sample_rate=i.samplerate, num_frames=i.frames,
                         num_channels=i.channels, bits_per_sample=16,
                         encoding=i.subtype)


def _load(filepath, normalize=True, channels_first=True, **kw):
    data, sr = sf.read(str(filepath), dtype="float32", always_2d=True)
    wav = torch.from_numpy(data)
    if channels_first:
        wav = wav.transpose(0, 1)
    return wav, sr


def _save(filepath, src, sample_rate, **kw):
    data = src.detach().cpu().numpy() if hasattr(src, "detach") else src
    if data.ndim == 2:          # channels-first -> frames x channels
        data = data.T
    sf.write(str(filepath), data, int(sample_rate))


torchaudio.info = _info
torchaudio.load = _load
torchaudio.save = _save
