# الإصلاحات

كل ملف هنا بيصلّح خطأ حقيقي في مكتبة تانية، وكلهم اتجربوا يوم 12 ديسمبر 2026.
`setup.sh` بيطبقهم تلقائي، فمش محتاج تعمل حاجة بإيدك إلا لو بتثبت من غير setup.sh.

| الملف | بيصلح إيه | بيتحط فين |
|---|---|---|
| `df_compat.py` | DeepFilterNet 0.5.6 بينده `torchaudio.info/load/save` اللي اتشالوا من torchaudio 2.9+ | بيتحمّل من `bin/deepFilter` قبل `df` |
| `basicsr_functional_tensor.py` | basicsr (Real-ESRGAN و GFPGAN) بيدوّر على `torchvision.transforms.functional_tensor` اللي اتشال في torchvision 0.29 | بينسخ لـ `.../site-packages/torchvision/transforms/functional_tensor.py` |
| `skvideo_npfloat.sh` | sk-video (RIFE) بيستخدم `np.float` و `np.int` اللي اتشالوا من numpy | بيعدّل `skvideo/io/ffmpeg.py` في مكانه |

## ليه shim ومش ترقية/تنزيل نسخة؟

لأن النسخ الأقدم من المكتبات دي بتكسر حاجات تانية شغالة (torchaudio الأقدم بيبوّظ faster-whisper،
و torchvision الأقدم بيكسر موديلات تانية). الإصلاح الصغير أوضح وأقل خطر، ولو المكتبة اتصلحت في نسخة جديدة
هتقدر تشيل الملف من غير ما تغيّر حاجة تانية.
