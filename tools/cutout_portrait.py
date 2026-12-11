"""Cut a character out of its painting on grey paper, for the campaign dialogues.

Usage: python tools/cutout_portrait.py <painting.png> <game/assets/art/portraits/<speaker>.png> [max_saturation]
Needs Pillow, NumPy and SciPy. The paper (low saturation, close to the sheet's brightness, fitted on its
border) touching the border, and large paper holes inside the figure, become transparent; the result is
cropped to the figure. Raise max_saturation (default 0.13) for a bluish paper (Brünnhilde: 0.19).
"""
import sys, numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage as ndi
src, dst = sys.argv[1], sys.argv[2]
sat_max = float(sys.argv[3]) if len(sys.argv) > 3 else 0.13
im = Image.open(src).convert('RGB')
a = np.asarray(im).astype(np.float32) / 255
mx, mn = a.max(2), a.min(2)
sat = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0)
# Paper brightness varies across the sheet: estimate it from the border pixels with a smooth plane.
h, w = mx.shape
yy, xx = np.mgrid[0:h, 0:w]
b = np.zeros_like(mx, bool); b[:8, :] = b[-8:, :] = b[:, :8] = b[:, -8:] = True
A = np.c_[xx[b], yy[b], np.ones(b.sum())]
coef, *_ = np.linalg.lstsq(A, mx[b], rcond=None)
paper_v = coef[0] * xx + coef[1] * yy + coef[2]
cand = (sat < sat_max) & (np.abs(mx - paper_v) < 0.13)
cand = ndi.binary_opening(cand, iterations=1)
lab, n = ndi.label(cand)
edge = np.unique(np.r_[lab[0], lab[-1], lab[:, 0], lab[:, -1]])
csz = ndi.sum(cand, lab, range(1, n + 1))
big = 1 + np.where(csz > 0.004 * cand.size)[0]
# Paper touching the border, and large paper holes enclosed by the figure (between an arm and the body).
bg = np.isin(lab, edge[edge > 0]) | np.isin(lab, big)
fg = ~bg
# Keep the largest figure blob(s) only: drop specks.
lab2, n2 = ndi.label(fg)
sizes = ndi.sum(fg, lab2, range(1, n2 + 1))
keep = np.isin(lab2, 1 + np.where(sizes > 0.002 * fg.size)[0])
keep = ndi.binary_closing(keep, iterations=2)
alpha = Image.fromarray((keep * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2))
out = im.convert('RGBA'); out.putalpha(alpha)
bbox = out.getbbox(); out = out.crop(bbox)
out.save(dst)
print(dst, out.size)
