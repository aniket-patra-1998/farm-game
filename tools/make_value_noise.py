"""The farm's one table of random numbers (art/textures/value_noise.png), which its shaders read their noise from
(shaders/value_noise.gdshaderinc) where they used to work out a sine for each corner of each cell: red a number for
each whole point of a 256 by 256 tile, green the number (37, 17) points on (the next layer up of noise in three
directions). The numbers are made by the sine they used, so the ground's patches look as they did
(the finish's grain was made another way: only its kind is the same). Our own, made here;
run again to make it again: python3 tools/make_value_noise.py"""
import cv2
import numpy as np

SIZE = 256
LAYER = (37, 17)   # value_noise.gdshaderinc NOISE_LAYER
OUT = "art/textures/value_noise.png"
x, y = np.meshgrid(np.arange(SIZE, dtype=np.float32), np.arange(SIZE, dtype=np.float32))
at = np.sin(x * np.float32(127.1) + y * np.float32(311.7)) * np.float32(43758.5453)
red = at - np.floor(at)
green = np.roll(red, (-LAYER[1], -LAYER[0]), (0, 1))
cv2.imwrite(OUT, (np.stack([np.zeros_like(red), green, red], 2) * 255 + 0.5).astype(np.uint8))
