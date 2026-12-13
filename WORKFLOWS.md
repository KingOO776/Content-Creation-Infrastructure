# الخطوات الجاهزة

كل أمر هنا اتجرب فعلاً واشتغل. الأوامر مكتوبة من جوه مجلد المستودع:

```bash
cd Content-Creation-Infrastructure
```

المخرجات بتروح في `work/`، واعمل المجلد الأول مرة واحدة:

```bash
mkdir -p work
```

## 1. ريل 9:16 من صورة واحدة

ده اللي عملنا بيه ريل اللوك الكامل: صورة واحدة، 5 لقطات بكاميرا متحركة، كابشن عربي، وموسيقى.

```bash
# أ) الكابشن: كل سطر في الملف بيتحول صورة PNG بخلفية شفافة
python3 Video_Automation/make_captions.py --lines examples/captions.txt --out work/cap

# ب) الموسيقى الخلفية (بتتولد بكود، مفيش حقوق عليها)
python3 Audio/make_bed.py --out work/bed.wav --duration 18

# ج) شوف لقطة من كل shot قبل ما تستنى الرندر (ثواني)
python3 Video_Automation/make_reel.py --input examples/sample.jpg --preview work/preview.png

# د) الرندر الكامل
python3 Video_Automation/make_reel.py --input examples/sample.jpg --out reel.mp4
```

النتيجة: 1080×1920، 30 فريم، 18 ثانية، H.264 + AAC، و `+faststart` جاهز للنشر.
الرندر بياخد حوالي دقيقة على معالج واحد. الملف ده هو نفسه اللي طلع ريل اللوك الكامل، بس الصورة والكابشن بقوا بارامترات.
مقاسات اللقطات (فين الكادر بيقف على الصورة) مضبوطة على صورة flat-lay بنسبة 1023×1280. لو صورتك مختلفة، عدّل `SHOTS` و `CARD_RECT` في أول الملف، واستخدم `--preview` عشان تشوف التغيير في ثانية.

## 2. فويس أوفر عربي

```bash
bash Audio/tts.sh "أهلاً بيكم، النهارده عندنا حاجة جديدة" work/voice.mp3

# صوت ست، وأسرع شوية
bash Audio/tts.sh --voice ar-EG-SalmaNeural --rate +10% "الكلام هنا" work/voice.mp3

# شوف كل الأصوات المتاحة
bash Audio/tts.sh --list
```

الأصوات المصرية: `ar-EG-ShakirNeural` (راجل)، `ar-EG-SalmaNeural` (ست).

## 3. تحويل كلام لنص مع التوقيت

```bash
# نص + توقيت كل مقطع
bash Audio/transcribe.sh work/voice.mp3

# ملف ترجمة srt جاهز للفيديو
bash Audio/transcribe.sh work/voice.mp3 --srt work/voice.srt
```

الموديل `small` بدقة int8: 4 ثواني كلام عربي اتفرغوا في 2.7 ثانية على معالج واحد.

## 4. تنضيف دوشة من تسجيل

```bash
bash Audio/denoise.sh noisy.wav work/clean.wav
```

بيشتغل بـ DeepFilterNet3. على 4 ثواني صوت كان أسرع من الوقت الحقيقي بحوالي 34 مرة.
بيستخدم الغلاف `bin/deepFilter` اللي setup.sh بيعمله، وهو اللي بيصلّح مشكلة torchaudio.

## 5. شيل خلفية صورة

```bash
bash Visuals/remove_bg.sh product.jpg work/product.png

# للمنتجات، الموديل isnet أدق
bash Visuals/remove_bg.sh product.jpg work/product.png --model isnet-general-use
```

أول مرة بتحمّل الموديل (حوالي 170 ميجا) وبيتحفظ بعدها.

## 6. تكبير صورة 4 مرات

```bash
bash Visuals/upscale.sh small.png work/big.png
bash Visuals/upscale.sh small.png work/big2x.png 2
```

256×256 بقت 1024×1024 في 19.7 ثانية. على معالج واحد بدون كارت شاشة.

## 7. إصلاح وش في صورة

```bash
bash Visuals/face_restore.sh old.jpg work/face.png
```

GFPGAN v1.4. بيشتغل على الوشوش بس، مش بيصلح الصورة كلها.

## 8. قص السكوت من فيديو

بديل auto-editor اللي مش شغال عندنا.

```bash
python3 Scripts/cut_silence.py input.mp4 work/short.mp4
python3 Scripts/cut_silence.py input.mp4 work/short.mp4 --threshold -30dB --min-silence 0.5
```

بيستخدم `silencedetect` من ffmpeg، وبيقطع بفلتر `select` في مرور واحد (بيعيد الترميز، فالصوت والصورة بيفضلوا متزامنين بالظبط). جرّب `--dry-run` الأول عشان تشوف المقاطع قبل ما تكتب ملف.

## 9. موازنة الصوت

```bash
bash Scripts/loudnorm.sh work/voice.wav work/voice_norm.wav

# لمستوى النشر على السوشيال (-14 LUFS)
bash Scripts/loudnorm.sh in.wav out.wav --lufs -14
```

## 10. كابشن عربي على صورة واحدة (اختبار سريع)

```bash
bash Scripts/arabic_caption.sh "لوك كامل" work/cap.png
```

وبتشوف الفرق بين كروم و drawtext بنفسك:

```bash
bash Scripts/arabic_font_test.sh
```

## 11. تحميل فيديو من النت

```bash
bash Scripts/download_video.sh "https://example.com/clip.mp4" work/
```

روابط الميديا المباشرة بتنزل عادي. **يوتيوب من IP السيرفر ده بيقف** على "Sign in to confirm you're not a bot"، نزّل على جهازك وارفع الملف.

## 12. موشن جرافيك بكود (Motion Canvas)

```bash
cd Video_Automation/motion_canvas
npm install
npx vite --port 3000 &
node render.mjs
```

بيطلع `output/project.mp4` بـ 1080×1080 و30 فريم من غير ما تفتح شاشة.
الملف اللي بتعدّل فيه هو `src/scenes/promo.tsx`، ومقاسات الفيديو في `src/project.ts`.

## 13. RIFE: تزويد الفريمات

```bash
bash Scripts/rife_interpolate.sh input.mp4 work/smooth.mp4 24
```

12 لـ 24 فريم: 14 فريم في 8 ثواني على 480×270. على 1080p بطيء جداً على المعالج، محتاج كارت شاشة.

## 14. كابشن على فيديو موجود (ffmpeg مباشرة)

لو عندك كابشن PNG جاهز من الخطوة 10:

```bash
ffmpeg -y -i in.mp4 -loop 1 -t 3 -i work/cap.png \
  -filter_complex "[0:v][1:v]overlay=x=0:y=880:enable='between(t,0.5,3.5)'" \
  -c:v libx264 -crf 19 -pix_fmt yuv420p -c:a copy -movflags +faststart out.mp4
```

## 15. تجميع فيديو بكود بايثون (MoviePy)

```bash
venvs/core/bin/python -c "
from moviepy import VideoFileClip, concatenate_videoclips
a = VideoFileClip('work/a.mp4'); b = VideoFileClip('work/b.mp4')
concatenate_videoclips([a, b]).write_videofile('work/joined.mp4', codec='libx264', audio_codec='aac')
"
```

## نصائح من التجربة

- **اعمل الرندر الصغير الأول.** `--preview` أو لقطة واحدة أرخص بكتير من الانتظار دقيقة وتلاقي حاجة غلط.
- **الموسيقى تحت الكلام.** خلي الموسيقى على -19 LUFS تقريباً، والكلام على -15.
- **متعتمدش على drawtext للعربي.** الكابشن بيتعمل PNG من كروم وبعدين يتحط overlay.
- **الترميز على معالج واحد:** استخدم `-preset medium -crf 19`. الـ preset الأبطأ بياخد وقت من غير فرق واضح على الموبايل.
