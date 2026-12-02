"""Decide REAL open gate vs vertical STRETCH from two frames of the same locked-off scene.
Needs only Pillow + numpy (pip install pillow numpy); no camera.

Usage:
  python compare_stretch_vs_real.py OPENGATE_3x2.png NORMAL_16x9.png

Both frames must be the RAW buffers at the same width (e.g. 3840x2560 and 3840x2160), extracted
with `ffmpeg -noautorotate`. Two hypotheses, compared by zero-mean normalized cross-correlation:
  STRETCH: the 3:2 is the 16:9 scaled vertically   -> squash 3:2 to 16:9 height, compare.
  REAL:    the 16:9 fits 1:1 inside the 3:2 (extra FOV top/bottom) -> slide-match at scale 1.0.
Higher NCC = better fit. A small 2D offset search absorbs minor camera movement.
"""
import sys
import numpy as np
from PIL import Image

if len(sys.argv) != 3:
    sys.exit(__doc__)

og = np.asarray(Image.open(sys.argv[1]).convert("L"), np.float32)   # 3:2, taller
n = np.asarray(Image.open(sys.argv[2]).convert("L"), np.float32)    # 16:9
S = 4
ogS = np.asarray(Image.fromarray(og).resize((og.shape[1] // S, og.shape[0] // S)), np.float32)
nS = np.asarray(Image.fromarray(n).resize((n.shape[1] // S, n.shape[0] // S)), np.float32)
W = ogS.shape[1]
x0, x1 = W // 8, W - W // 8


def ncc(a, b):
    a = a - a.mean(); b = b - b.mean()
    da = np.sqrt((a * a).sum()); db = np.sqrt((b * b).sum())
    return -1.0 if da == 0 or db == 0 else float((a * b).sum() / (da * db))


# REAL: n (H_n tall) matches a band of og (taller), scale 1.0
H_n = nS.shape[0]
best_real = (-2, None)
for dy in range(0, ogS.shape[0] - H_n + 1):
    for dx in range(-8, 9, 2):
        if x0 + dx < 0 or x1 + dx > W:
            continue
        s = ncc(ogS[dy:dy + H_n, x0 + dx:x1 + dx], nS[:, x0:x1])
        if s > best_real[0]:
            best_real = (s, (dy, dx))

# STRETCH: squash og to n's height, compare
og_sq = np.asarray(Image.fromarray(ogS).resize((W, H_n)), np.float32)
best_str = (-2, None)
for dy in range(-8, 9, 2):
    for dx in range(-8, 9, 2):
        ys0, ys1 = max(0, dy), H_n + min(0, dy)
        if x0 + dx < 0 or x1 + dx > W:
            continue
        a = og_sq[ys0:ys1, x0 + dx:x1 + dx]
        b = nS[ys0 - dy:ys1 - dy, x0:x1]
        if a.shape == b.shape:
            s = ncc(a, b)
            if s > best_str[0]:
                best_str = (s, (dy, dx))

print("REAL    (16:9 fits 1:1 inside the 3:2):  NCC = %.4f  at offset %s" % best_real)
print("STRETCH (3:2 is 16:9 scaled vertically): NCC = %.4f  at offset %s" % best_str)
if best_real[0] > best_str[0] + 0.01:
    print(">>> VERDICT: REAL OPEN GATE (genuine extra field of view).")
elif best_str[0] > best_real[0] + 0.01:
    print(">>> VERDICT: STRETCHED (no extra field of view).")
else:
    print(">>> Inconclusive (scores too close): the camera likely moved between takes.")
