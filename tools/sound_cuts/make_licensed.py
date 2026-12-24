"""Cuts the sounds that may be in the game but not in this public repository (art/sound/SOURCES.md, "Not in this
repository"): the owner's downloads from Pixabay, whose licence forbids handing the files on by themselves.

python3 tools/sound_cuts/make_licensed.py <folder with the downloads> <folder to write to>

The same preparation as the other recordings (make_sounds.py: `level`, `make_bed`, the same targets), with a longer
fade where a cut ends inside a call. Write into the private repository (farm-game-licensed) and into art/licensed/.
The cut list below is the whole recipe: change it and run again.
"""
import pathlib
import sys

import numpy as np

import make_sounds as ours

# name -> (its download, [(start s, end s, fade in s, fade out s), ...]); each cut becomes <name>_<n>.ogg
CALLS = {
    "horse": ("tanweraman-horse-running-hq-247600.mp3", [(0.3, 2.08, 0.02, 0.1), (2.4, 4.3, 0.01, 0.12)]),
    "tiger": ("mollyroselee-tiger-chuffing-ai-generated-431319.mp3",
              [(0.0, 1.8, 0.008, 0.4), (3.0, 4.6, 0.02, 0.4), (5.0, 6.75, 0.05, 0.15)]),
    "lion": ("engyclick-lion-roaring-sound-effect-440951.mp3", [(0.25, 1.9, 0.008, 0.15), (5.35, 7.2, 0.008, 0.2)]),
    "lioness": ("engyclick-lion-roaring-sound-effect-440951.mp3", [(3.2, 4.9, 0.02, 0.2), (16.1, 17.95, 0.008, 0.2)]),
    "wolf_a": ("magiaz-wolf_howl-385763.mp3", [(0.05, 3.6, 0.01, 0.6)]),
    "wolf_b": ("freeeverythingxx-wolf-howl-268619.mp3", [(0.05, 3.4, 0.01, 1.0)]),
    "bear": ("universfield-bear-growl-191995.mp3", [(0.0, 1.25, 0.008, 0.05)]),
    "stag": ("hari0127sound-deer-wild-animal-roar-sounnd-mks0127-378527.mp3",
             [(0.4, 2.5, 0.02, 0.4), (6.4, 8.7, 0.15, 0.3)]),
    "moose": ("hari0127sound-deer-wild-animal-roar-sounnd-mks0127-378527.mp3", [(0.4, 2.3, 0.02, 0.4)]),
    "squirrel": ("rzalmanialmani-indian-palm-squirrel-sound-371055.mp3",
                 [(0.25, 1.65, 0.005, 0.05), (30.9, 32.3, 0.005, 0.05)]),
    "songbird": ("rzalmanialmani-bulbul-bird-call-360568.mp3",
                 [(4.1, 5.4, 0.02, 0.1), (6.2, 7.7, 0.02, 0.1), (14.7, 16.0, 0.02, 0.1)]),
}
# name -> (its download, start s, length s): the forest, once round (the recording says the same thing twice)
BEDS = {"forest": ("tanweraman-wild-africa-forest-part-2-hq-356809.mp3", 1.0, 40.0)}


def cut(x: np.ndarray, start: float, end: float, rise: float, fall: float) -> np.ndarray:
    y = x[int(start * ours.SR):int(end * ours.SR)].copy()
    n_in, n_out = int(rise * ours.SR), int(fall * ours.SR)
    y[:n_in] *= np.linspace(0, 1, n_in)[:, None]
    y[-n_out:] *= (np.linspace(1, 0, n_out) ** 1.5)[:, None]
    return ours.level(y, ours.VOICE_RMS_DB)


def main(src: pathlib.Path, out: pathlib.Path) -> None:
    for name, (file, cuts) in CALLS.items():
        x = ours.load(src / file, 1)
        for k, c in enumerate(cuts, 1):
            ours.write(cut(x, *c), out / f"{name}_{k}.ogg", 5)
    for name, (file, start, length) in BEDS.items():
        bed = ours.make_bed(ours.load(src / file, 2), start, length)
        ours.write(ours.level(bed, ours.BED_RMS_DB, ours.BED_LOW_CUT), out / f"{name}.ogg", 3)


if __name__ == "__main__":
    main(pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2]))
