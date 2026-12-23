"""The water's one small picture (art/textures/water_ripples.png), a tile that repeats without a seam: red and green
how the surface slopes in its ripples (across, down), blue the web of light they gather on the bed, alpha soft clouds
passing in it (shaders/water3d.gdshader). Our own, made here; run again to make it again:
python3 tools/make_water_ripples.py"""
import cv2
import numpy as np

SIZE = 256
OUT = "art/textures/water_ripples.png"
rng = np.random.default_rng(7)
fx, fy = np.meshgrid(np.fft.fftfreq(SIZE) * SIZE, np.fft.fftfreq(SIZE) * SIZE, indexing="ij")
far = np.hypot(fx, fy)


def waves(across, spread):
    """A random surface whose waves come about `across` times in the tile (`spread`: how much that varies)."""
    keep = np.exp(-((np.log(np.maximum(far, 0.01) / across)) / spread) ** 2)
    keep[0, 0] = 0.0
    out = np.real(np.fft.ifft2(np.fft.fft2(rng.standard_normal((SIZE, SIZE))) * keep))
    return out / out.std()


top = waves(3.2, 0.4) + 0.16 * waves(8, 0.4)
spec = np.fft.fft2(top / top.std())
down = np.real(np.fft.ifft2(spec * 2j * np.pi * fx / SIZE))
over = np.real(np.fft.ifft2(spec * 2j * np.pi * fy / SIZE))
most = 3 * max(down.std(), over.std())
red, green = (np.clip(0.5 + 0.5 * s / most, 0, 1) for s in (down, over))
web = sum(0.6 * np.exp(-np.abs(waves(4, 0.35)) * 2.6) for _ in range(2))
web = np.clip(cv2.GaussianBlur(np.tile(web, (3, 3)), (0, 0), 1.2)[SIZE:2 * SIZE, SIZE:2 * SIZE], 0, 1)
clouds = 1 / (1 + np.exp(-1.6 * (waves(2, 0.5) + 0.25 * waves(5, 0.4) - 0.3)))
cv2.imwrite(OUT, (np.stack([web, green, red, clouds], 2) * 255 + 0.5).astype(np.uint8))
