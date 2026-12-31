from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter
import io
import struct

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
IMG = ROOT / "img"

GROUPS = [
    ("plantes-1.png", [219,511,804,1093], [130,400,670,945], 98,
     "demonsage marefoil stunted_silverleaf wilted_peacebloom peacebloom silverleaf earthroot mageroyal briarthorn stranglekelp bruiseweed wild_steelbloom grave_moss kingsblood liferoot fadeleaf"),
    ("plantes-2.png", [293,610,926,1244], [95,330,565,800], 84,
     "goldthorn khadgars_whisker wintersbite firebloom purple_lotus arthas_tears sungrass blindweed ghost_mushroom gromsblood golden_sansam dreamfoil mountain_silversage plaguebloom icecap black_lotus"),
    ("minerais-1.png", [288,609,930,1251], [120,420,737], 104,
     "poor_copper copper incendicite tin bloodstone ooze_silver silver iron ooze_iron indurium gold ooze_gold"),
    ("minerais-2.png", [220,552,885,1218], [112,440,769], 114,
     "mithril ooze_mithril dark_iron ooze_truesilver truesilver ooze_thorium thorium ooze_rich_thorium rich_thorium big_obsidian obsidian"),
    ("peche-cuirs.png", [214,511,807,1102], [111,385,655,930], 98,
     "eel fish fish_dark fish_deviate fish_fire fish_sage oil wreck leather_light leather_medium leather_heavy leather_thick leather_rugged"),
    ("objets.png", [198,484,770,1055], [145,428,710,995], 103,
     "barrel book chest clam crate lockbox power_blue power_green power_red power_yellow mailbox purse scroll thing"),
]

def blp(im, target):
    im = im.convert("RGBA")
    levels = []
    size = im.width
    while size >= 1:
        mip = im.resize((size, size), Image.Resampling.LANCZOS)
        if size < 4:
            mip = mip.resize((4, 4), Image.Resampling.NEAREST)
        buf = io.BytesIO()
        mip.save(buf, "DDS", pixel_format="DXT5")
        levels.append(buf.getvalue()[128:])
        size //= 2
    offsets, pos = [], 1172
    for level in levels:
        offsets.append(pos)
        pos += len(level)
    pad = lambda values: values + [0] * (16 - len(values))
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_bytes(b"BLP2" + struct.pack("<I4B2I", 1, 2, 8, 7, 1, im.width, im.height)
                       + struct.pack("<16I", *pad(offsets))
                       + struct.pack("<16I", *pad([len(v) for v in levels]))
                       + bytes(1024) + b"".join(levels))

def icon(sheet, x, y, radius):
    r = round(radius * .78)
    im = sheet.crop((x-r, y-r, x+r, y+r)).convert("RGBA")
    mask = Image.new("L", im.size)
    ImageDraw.Draw(mask).ellipse((1, 1, 2*r-2, 2*r-2), fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(1.4))
    im.putalpha(mask)
    return im.resize((128,128), Image.Resampling.LANCZOS)

def wreath(sheet, x, y, radius):
    r = round(radius * 1.22)
    im = sheet.crop((x-r,y-r,x+r,y+r)).convert("RGBA")
    mask = Image.new("L", im.size)
    d = ImageDraw.Draw(mask)
    c = r
    outer, inner = round(radius*1.14), round(radius*.77)
    d.ellipse((c-outer,c-outer,c+outer,c+outer),fill=255)
    d.ellipse((c-inner,c-inner,c+inner,c+inner),fill=0)
    # Retirer le fond bleu nuit entre les feuilles et autour de la couronne.
    for px in range(im.width):
        for py in range(im.height):
            red, green, blue, _ = im.getpixel((px, py))
            intensity = max(red, green, blue)
            opacity = min(255, max(0, (intensity - 44) * 5))
            mask.putpixel((px, py), min(mask.getpixel((px, py)), opacity))
    mask = mask.filter(ImageFilter.GaussianBlur(0.7))
    im.putalpha(mask)
    return im.resize((256,256), Image.Resampling.LANCZOS)

def main():
    seen = set()
    for filename, xs, ys, radius, names in GROUPS:
        sheet = Image.open(HERE / "beacon_art" / filename)
        for i, name in enumerate(names.split()):
            assert name not in seen
            seen.add(name)
            blp(icon(sheet, xs[i%4], ys[i//4], radius), IMG / "nodes" / "paint" / (name+".blp"))
    assert len(seen) == 82, len(seen)
    sheet = Image.open(HERE / "beacon_art" / "plantes-2.png")
    blp(wreath(sheet,293,95,84), IMG / "deco_signature.blp")
    print("82 icônes et couronne générées")

if __name__ == "__main__":
    main()
