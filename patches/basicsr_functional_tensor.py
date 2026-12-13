# إصلاح لـ basicsr (اللي Real-ESRGAN و GFPGAN بيستخدموه) مع torchvision 0.29.
# basicsr بيعمل: from torchvision.transforms.functional_tensor import rgb_to_grayscale
# والملف ده اتشال من torchvision. الحل: نرجّعه يبص على المكان الجديد.
#
# setup.sh بينسخ الملف ده لمكانه الصح:
#   venvs/torch/lib/python3.10/site-packages/torchvision/transforms/functional_tensor.py
from torchvision.transforms._functional_tensor import *  # noqa: F401,F403
from torchvision.transforms._functional_tensor import rgb_to_grayscale  # noqa: F401
