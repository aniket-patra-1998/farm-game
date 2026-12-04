#!/usr/bin/env python3
"""Makes the game's fonts (owner's pick D, 4 Dec: Titan One for titles and numbers, Baloo 2 for words) into fonts/:
- BarnSans.ttf: Baloo 2 SemiBold (its variable font at weight 600), Latin only (the Devanagari half dropped: a
  third the size), drawn 1.15 larger so its small letters read as large as the old Poppins at the same size, its
  line height cut to the Latin letters' own (Baloo's tall Devanagari marks left a gap over every line);
- BarnNumbers.ttf: Titan One with every digit one width, centred (a number that changes never shifts sideways);
- TitanOne-Regular.ttf is used as it is (titles, buttons).
Modified Versions under the SIL OFL (fonts/OFL-Baloo2.txt, fonts/OFL-TitanOne.txt), renamed as it asks ("Titan"
is a Reserved Font Name). The sources: Google Fonts (ofl/baloo2, ofl/titanone).
    python3 tools/make_fonts.py <path to Baloo2[wght].ttf> <path to TitanOne-Regular.ttf>
"""
import os, sys
from fontTools.ttLib import TTFont
from fontTools.ttLib.scaleUpem import scale_upem
from fontTools.varLib import instancer
from fontTools import subset

HERE = os.path.dirname(os.path.abspath(__file__))
FONTS = os.path.join(HERE, "..", "fonts")
GROW = 1.15                   # BarnSans drawn this much larger (x-height to match the old face)
ASCENT, DESCENT = 1050, -330  # BarnSans' line, of 1000: the Latin letters and their accents
LATIN = "U+0000-024F,U+02C6-02DD,U+2000-206F,U+20A0-20CF,U+2100-218F,U+2190-21FF,U+2212,U+2219,U+25A0-25FF,U+2600-27BF"


def rename(font, old, new):
    for rec in font["name"].names:
        s = rec.toUnicode()
        if rec.nameID in (1, 3, 4, 16, 21):
            rec.string = s.replace(old, new)
        elif rec.nameID == 6:
            rec.string = s.replace(old.replace(" ", ""), new.replace(" ", "")).replace(old, new.replace(" ", ""))


def sans(src):
    font = instancer.instantiateVariableFont(TTFont(src), {"wght": 600}, updateFontNames=True)
    opts = subset.Options()
    opts.layout_features = ["*"]
    opts.name_IDs = ["*"]
    sub = subset.Subsetter(opts)
    sub.populate(unicodes=subset.parse_unicodes(LATIN))
    sub.subset(font)
    scale_upem(font, round(1000 * GROW))
    font["head"].unitsPerEm = 1000   # (every outline and metric now GROW larger at the same size)
    hhea, os2 = font["hhea"], font["OS/2"]
    hhea.ascent, hhea.descent, hhea.lineGap = ASCENT, DESCENT, 0
    os2.sTypoAscender, os2.sTypoDescender, os2.sTypoLineGap = ASCENT, DESCENT, 0
    os2.usWinAscent, os2.usWinDescent = ASCENT, -DESCENT
    rename(font, "Baloo 2", "Barn Sans")
    font.save(os.path.join(FONTS, "BarnSans.ttf"))


def numbers(src):
    font = TTFont(src)
    cmap, hmtx, glyf = font.getBestCmap(), font["hmtx"], font["glyf"]
    digits = [cmap[ord(str(d))] for d in range(10)]
    wide = max(hmtx[g][0] for g in digits)
    for g in digits:
        adv, lsb = hmtx[g]
        dx = (wide - adv) // 2
        glyph = glyf[g]
        if dx and glyph.numberOfContours != 0:
            if glyph.isComposite():
                for comp in glyph.components:
                    comp.x += dx
            else:
                glyph.coordinates.translate((dx, 0))
            glyph.recalcBounds(glyf)
        hmtx[g] = (wide, lsb + dx)
    rename(font, "Titan One", "Barn Numbers")
    font.save(os.path.join(FONTS, "BarnNumbers.ttf"))


if __name__ == "__main__":
    sans(sys.argv[1])
    numbers(sys.argv[2])
    print("wrote fonts/BarnSans.ttf, fonts/BarnNumbers.ttf")
