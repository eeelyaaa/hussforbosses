"""Contact sheet of the portraits: 2x at 256 and 96 px on a grey well colour. blender -b --python this -- RENDERS OUT"""
import bpy, sys, os, numpy as np
a = sys.argv[sys.argv.index("--") + 1:]
ids = ["z1_t1", "z2_t2", "z3_t3", "z4_t4", "z5_t5", "z6_t6"]
def load(p):
    im = bpy.data.images.load(p); return np.array(im.pixels[:]).reshape(im.size[1], im.size[0], 4)
def down(x, n):
    f = x.shape[0] // n; return x.reshape(n, f, n, f, 4).mean(axis=(1, 3))
W = 6 * 266; H = 256 + 96 + 30
C = np.zeros((H, W, 4), dtype=np.float32); C[:] = (0.62, 0.65, 0.72, 1)
def paste(img, x, y):  # y from bottom
    h, w = img.shape[:2]; al = img[..., 3:4]
    C[y:y+h, x:x+w, :3] = img[..., :3] * al + C[y:y+h, x:x+w, :3] * (1 - al)
for i, c in enumerate(ids):
    big = load(os.path.join(a[0], c + "_portrait@2x.png"))
    s256 = down(big, 256) if False else big.reshape(256, 2, 256, 2, 4).mean(axis=(1, 3))
    paste(s256, i * 266 + 5, 116)
    s96 = np.array(bpy.data.images.new("t", 96, 96).pixels[:]) if False else None
    # 96 px: nearest-area resample of the 512 (not an integer factor): sample by index
    idx = (np.arange(96) * 512 / 96).astype(int)
    sm = big[np.ix_(idx, idx)]
    paste(sm, i * 266 + 85, 10)
im = bpy.data.images.new("sheet", W, H); im.pixels = C.ravel(); im.filepath_raw = a[1]; im.file_format = "PNG"; im.save()
