"""Cut a character out of its painting on grey paper, for the campaign dialogues.

Usage: python tools/cutout_portrait.py <painting.png> <game/assets/art/portraits/<speaker>.png> [max_saturation]
Needs Pillow, NumPy and SciPy. The paper (low saturation, close to the sheet's brightness, fitted on its
border) touching the border, and large paper holes inside the figure, become transparent. The grey paper
smudged along the edges of thick parts goes too (thin parts such as a whip or a spear keep their pixels),
the edge is softened and its paper tint removed; the result is cropped to the figure.
Raise max_saturation (default 0.13) for a bluish paper (Brünnhilde: 0.17; at 0.19 her dull purple shield
went with the paper).
"""
import sys, numpy as np
from PIL import Image
from scipy import ndimage as ndi

HALO_TOLERANCE = 0.26  # how far from the paper's brightness a grey edge pixel may be and still go
HALO_BAND = 10         # how deep (px) into the figure's edge grey paper is looked for
THIN = 7               # parts narrower than about twice this keep their edge pixels
SMOOTH = 1.5           # contour smoothing (px)
FEATHER = 1.0          # edge softness (px)

src, dst = sys.argv[1], sys.argv[2]
sat_max = float(sys.argv[3]) if len(sys.argv) > 3 else 0.13
im = Image.open(src).convert('RGB')
a = np.asarray(im).astype(np.float32) / 255
mx, mn = a.max(2), a.min(2)
sat = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0)
# Paper colour varies across the sheet: estimate it from the border pixels with a smooth plane per channel.
h, w = mx.shape
yy, xx = np.mgrid[0:h, 0:w]
b = np.zeros_like(mx, bool); b[:8, :] = b[-8:, :] = b[:, :8] = b[:, -8:] = True
A = np.c_[xx[b], yy[b], np.ones(b.sum())]
plane = np.stack([xx.ravel(), yy.ravel(), np.ones(h * w)])
paper = np.stack([(np.linalg.lstsq(A, a[..., c][b], rcond=None)[0] @ plane).reshape(h, w) for c in range(3)], 2)
paper_v = paper.max(2)
cand = (sat < sat_max) & (np.abs(mx - paper_v) < 0.13)
cand = ndi.binary_opening(cand, iterations=1)
lab, n = ndi.label(cand)
edge = np.unique(np.r_[lab[0], lab[-1], lab[:, 0], lab[:, -1]])
csz = ndi.sum(cand, lab, range(1, n + 1))
big = 1 + np.where(csz > 0.004 * cand.size)[0]
# Paper touching the border, and large paper holes enclosed by the figure (between an arm and the body).
fg = ~(np.isin(lab, edge[edge > 0]) | np.isin(lab, big))
lab2, n2 = ndi.label(fg)
sizes = ndi.sum(fg, lab2, range(1, n2 + 1))
keep = np.isin(lab2, 1 + np.where(sizes > 0.002 * fg.size)[0])
keep = ndi.binary_closing(keep, iterations=2)
# Grey halo: paper-like pixels along the edges of thick parts, connected to the outside.
greyish = (sat < sat_max + 0.04) & (np.abs(mx - paper_v) < HALO_TOLERANCE)
core = ndi.binary_erosion(keep, iterations=THIN)
zone = keep & ~ndi.binary_erosion(keep, iterations=HALO_BAND) & ndi.binary_dilation(core, iterations=THIN + HALO_BAND)
out = ~keep | (greyish & zone)
lab3, _ = ndi.label(out)
outside = np.unique(lab3[~keep]); outside = outside[outside > 0]
k = ~np.isin(lab3, outside)
# Drop the specks left over.
lab4, n4 = ndi.label(k)
sizes = ndi.sum(k, lab4, range(1, n4 + 1))
k = np.isin(lab4, 1 + np.where(sizes > 0.002 * k.size)[0])
k = ndi.gaussian_filter(k.astype(float), SMOOTH) > 0.5
alpha = ndi.gaussian_filter(k.astype(float), FEATHER)
# Remove the paper tint from the soft edge: colour = (seen - (1 - alpha) * paper) / alpha.
al = np.clip(alpha, 1e-3, 1)[..., None]
rgb = np.where(alpha[..., None] > 0.02, np.clip((a - (1 - al) * paper) / al, 0, 1), a)
result = Image.fromarray((np.dstack([rgb, alpha]) * 255).clip(0, 255).astype(np.uint8), 'RGBA')
result = result.crop(result.getbbox())
result.save(dst)
print(dst, result.size)
